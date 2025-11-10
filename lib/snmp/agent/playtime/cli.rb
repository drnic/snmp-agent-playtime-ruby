require 'optparse'
require_relative 'agent'
require_relative 'trap_sender'

module Snmp
  module Agent
    module Playtime
      class CLI
        def initialize(args)
          @options = {
            port: 16161,
            trap_targets: [],
            trap_interval: 15
          }
          @args = args
          @agent = nil
          @trap_sender = nil
        end

        def run
          parse_options

          validate_options

          setup_signal_handlers

          start_services

          # Keep main thread alive
          sleep
        rescue Interrupt
          # Handled by signal handler
        rescue => e
          puts "Error: #{e.message}"
          exit 1
        end

        private

        def parse_options
          parser = OptionParser.new do |opts|
            opts.banner = "Usage: snmp-agent-playtime [options]"
            opts.separator ""
            opts.separator "Options:"

            opts.on("-p", "--port PORT", Integer, "Agent listening port (default: 16161)") do |port|
              @options[:port] = port
            end

            opts.on("-t", "--trap-target TARGET", "Trap target in format HOST[:PORT] (default port: 162, repeatable)") do |target|
              @options[:trap_targets] << target
            end

            opts.on("-i", "--trap-interval SECONDS", Integer, "Trap emission interval in seconds (default: 15)") do |interval|
              @options[:trap_interval] = interval
            end

            opts.on("-h", "--help", "Show this help message") do
              puts opts
              exit 0
            end

            opts.on("-v", "--version", "Show version") do
              puts "snmp-agent-playtime version #{Snmp::Agent::Playtime::VERSION}"
              exit 0
            end
          end

          parser.parse!(@args)
        end

        def validate_options
          # Validate port range
          unless (1..65535).include?(@options[:port])
            raise "Port must be between 1 and 65535"
          end

          # Validate trap interval
          if @options[:trap_interval] <= 0
            raise "Trap interval must be positive"
          end

          # Parse and validate trap targets
          @options[:parsed_targets] = @options[:trap_targets].map do |target_str|
            parse_and_validate_target(target_str)
          end
        end

        def parse_and_validate_target(target_str)
          target = TrapSender.parse_target(target_str)

          unless (1..65535).include?(target[:port])
            raise "Invalid port in trap target '#{target_str}': must be between 1 and 65535"
          end

          target
        rescue => e
          raise "Invalid trap target '#{target_str}': #{e.message}"
        end

        def setup_signal_handlers
          ['INT', 'TERM'].each do |signal|
            Signal.trap(signal) do
              puts "\nShutting down..."
              @trap_sender&.stop
              @agent&.stop
              exit 0
            end
          end
        end

        def start_services
          # Start SNMP agent
          @agent = Agent.new(port: @options[:port])

          # Start trap sender if targets are configured
          if @options[:parsed_targets].any?
            @trap_sender = TrapSender.new(
              targets: @options[:parsed_targets],
              interval: @options[:trap_interval],
              agent: @agent
            )
            @trap_sender.start
          end

          # Start agent (blocks)
          @agent.start
        end
      end
    end
  end
end
