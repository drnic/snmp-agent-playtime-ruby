require 'snmp'

module Snmp
  module Agent
    module Playtime
      class TrapSender
        attr_reader :interval, :targets, :running

        def initialize(targets:, interval: 15, agent:)
          @targets = targets
          @interval = interval
          @agent = agent
          @running = false
          @thread = nil
        end

        def start
          return if @running
          @running = true

          @thread = Thread.new do
            puts "Trap sender started - sending to #{@targets.size} target(s) every #{@interval}s"
            @targets.each { |t| puts "  - #{t[:host]}:#{t[:port]}" }

            while @running
              sleep @interval
              send_traps if @running
            end
          end
        end

        def stop
          @running = false
          @thread&.join(1)
          puts "Trap sender stopped"
        end

        def send_traps
          random_value = @agent.random_number

          @targets.each do |target|
            begin
              send_trap_to_target(target, random_value)
            rescue => e
              puts "Failed to send trap to #{target[:host]}:#{target[:port]}: #{e.message}"
            end
          end
        end

        private

        def send_trap_to_target(target, random_value)
          # Create a TrapListener-style connection for sending traps
          socket = UDPSocket.new

          begin
            # Create varbind list for the trap
            varbind_list = SNMP::VarBindList.new([
              SNMP::VarBind.new('1.3.6.1.2.1.1.3.0', SNMP::TimeTicks.new(get_uptime)),
              SNMP::VarBind.new('1.3.6.1.6.3.1.1.4.1.0', SNMP::ObjectId.new('1.3.6.1.2.1.999.2.1')),
              SNMP::VarBind.new('1.3.6.1.2.1.999.1.0', SNMP::Integer.new(random_value))
            ])

            # Create SNMPv2 trap PDU
            trap_pdu = SNMP::SNMPv2_Trap.new(rand(1000000), varbind_list)

            # Create SNMP message
            message = SNMP::Message.new(:SNMPv2c, 'public', trap_pdu)

            # Send the trap
            socket.send(message.encode, 0, target[:host], target[:port])
          ensure
            socket.close
          end
        end

        def get_uptime
          # Uptime in centiseconds since agent start
          ((Time.now - @agent.instance_variable_get(:@start_time)) * 100).to_i
        end

        def self.parse_target(target_string)
          if target_string.include?(':')
            host, port = target_string.split(':', 2)
            { host: host, port: port.to_i }
          else
            { host: target_string, port: 162 }
          end
        end
      end
    end
  end
end
