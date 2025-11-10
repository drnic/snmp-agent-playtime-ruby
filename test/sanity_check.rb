#!/usr/bin/env ruby

require_relative '../lib/snmp/agent/playtime'
require 'snmp'
require 'timeout'

class SanityCheck
  TEST_AGENT_PORT = 16170
  TEST_TRAP_PORT = 16171

  def initialize
    @agent = nil
    @trap_sender = nil
    @agent_thread = nil
    @trap_listener = nil
    @received_traps = []
    @passed_checks = 0
    @total_checks = 0
  end

  def run
    puts "=" * 60
    puts "SNMP Agent Playtime - Sanity Check"
    puts "=" * 60
    puts

    begin
      check("Starting SNMP agent") { start_agent }
      check("Agent responds to standard system OIDs") { test_system_oids }
      check("Agent responds to custom random number OID") { test_random_number_oid }
      check("Random number values change between requests") { test_random_number_changes }
      check("Agent handles GETNEXT requests") { test_getnext }
      check("Starting trap listener") { start_trap_listener }
      check("Starting trap sender") { start_trap_sender }
      check("Receiving traps") { test_trap_reception }
      check("Traps contain valid random number") { test_trap_content }
      check("Clean shutdown") { clean_shutdown }

      print_summary
    rescue => e
      puts "\n❌ Fatal error: #{e.message}"
      puts e.backtrace.first(5).join("\n")
      exit 1
    end
  end

  private

  def check(description, &block)
    @total_checks += 1
    print "#{description}... "

    begin
      block.call
      puts "✓ PASS"
      @passed_checks += 1
      true
    rescue => e
      puts "✗ FAIL"
      puts "  Error: #{e.message}"
      false
    end
  end

  def start_agent
    @agent = Snmp::Agent::Playtime::Agent.new(port: TEST_AGENT_PORT)
    @agent_thread = Thread.new { @agent.start }
    sleep 0.5 # Give agent time to start

    raise "Agent failed to start" unless @agent.running
  end

  def test_system_oids
    SNMP::Manager.open(host: 'localhost', port: TEST_AGENT_PORT, version: :SNMPv2c) do |manager|
      # Test sysDescr
      response = manager.get([Snmp::Agent::Playtime::Agent::SYSTEM_DESCR_OID])
      raise "No response for sysDescr" if response.varbind_list.empty?

      desc = response.varbind_list.first.value.to_s
      raise "Invalid sysDescr" unless desc.include?("SNMP Agent Playtime")

      # Test sysName
      response = manager.get([Snmp::Agent::Playtime::Agent::SYSTEM_NAME_OID])
      raise "No response for sysName" if response.varbind_list.empty?

      name = response.varbind_list.first.value.to_s
      raise "Empty sysName" if name.empty?
    end
  end

  def test_random_number_oid
    SNMP::Manager.open(host: 'localhost', port: TEST_AGENT_PORT, version: :SNMPv2c) do |manager|
      response = manager.get([Snmp::Agent::Playtime::Agent::RANDOM_NUMBER_OID])
      raise "No response for random number OID" if response.varbind_list.empty?

      value = response.varbind_list.first.value.to_i
      raise "Random number #{value} out of range" unless (0..1000).include?(value)
    end
  end

  def test_random_number_changes
    values = []

    SNMP::Manager.open(host: 'localhost', port: TEST_AGENT_PORT, version: :SNMPv2c) do |manager|
      10.times do
        response = manager.get([Snmp::Agent::Playtime::Agent::RANDOM_NUMBER_OID])
        values << response.varbind_list.first.value.to_i
      end
    end

    unique_values = values.uniq.size
    raise "All 10 random values were identical" if unique_values == 1
  end

  def test_getnext
    SNMP::Manager.open(host: 'localhost', port: TEST_AGENT_PORT, version: :SNMPv2c) do |manager|
      response = manager.get_next(['1.3.6.1.2.1.1'])
      raise "No response for GETNEXT" if response.varbind_list.empty?

      oid = response.varbind_list.first.name.to_s
      puts "GETNEXT returned OID: #{oid}" if ENV['DEBUG']

      # Accept both numeric and symbolic formats
      # sysDescr (SNMPv2-MIB::sysDescr.0) is the correct next OID after 1.3.6.1.2.1.1
      unless oid.start_with?('1.3.6.1.2.1.1') || oid.include?('system') || oid.include?('sys')
        raise "GETNEXT returned unexpected OID: #{oid}"
      end
    end
  end

  def start_trap_listener
    @trap_listener = Thread.new do
      trap_listener = SNMP::TrapListener.new(port: TEST_TRAP_PORT, host: '0.0.0.0') do |manager|
        manager.on_trap_default do |trap|
          @received_traps << trap
        end
      end
      trap_listener.join
    end

    sleep 0.5 # Give listener time to start
  end

  def start_trap_sender
    targets = [{ host: 'localhost', port: TEST_TRAP_PORT }]
    @trap_sender = Snmp::Agent::Playtime::TrapSender.new(
      targets: targets,
      interval: 2,
      agent: @agent
    )
    @trap_sender.start

    raise "Trap sender failed to start" unless @trap_sender.running
  end

  def test_trap_reception
    # Wait for at least one trap (with timeout)
    Timeout.timeout(5) do
      sleep 0.1 until @received_traps.any?
    end

    raise "No traps received" if @received_traps.empty?
  end

  def test_trap_content
    raise "No traps to check" if @received_traps.empty?

    trap = @received_traps.first

    # Debug: print all OIDs in trap
    if ENV['DEBUG']
      puts "Trap varbinds:"
      trap.varbind_list.each { |vb| puts "  #{vb.name} = #{vb.value}" }
    end

    # Find the random number varbind (handles both numeric and symbolic OID formats)
    random_varbind = trap.varbind_list.find do |vb|
      oid_str = vb.name.to_s
      oid_str == '1.3.6.1.2.1.999.1.0' || oid_str.include?('mib-2.999.1.0')
    end

    raise "Trap missing random number OID" unless random_varbind

    value = random_varbind.value.to_i
    raise "Random number in trap out of range: #{value}" unless (0..1000).include?(value)
  end

  def clean_shutdown
    @trap_sender&.stop
    @agent&.stop
    @trap_listener&.kill
    @agent_thread&.join(1)

    raise "Agent still running after shutdown" if @agent&.running
    raise "Trap sender still running after shutdown" if @trap_sender&.running
  end

  def print_summary
    puts
    puts "=" * 60
    puts "Summary: #{@passed_checks}/#{@total_checks} checks passed"
    puts "=" * 60

    if @passed_checks == @total_checks
      puts "✓ All checks passed! Agent is working correctly."
      exit 0
    else
      puts "✗ Some checks failed. Please review the output above."
      exit 1
    end
  end
end

SanityCheck.new.run
