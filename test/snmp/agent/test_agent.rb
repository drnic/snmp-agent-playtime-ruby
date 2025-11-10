require "test_helper"
require "snmp/agent/playtime/agent"
require "timeout"

class TestAgent < Minitest::Test
  def setup
    # Use a unique port based on object_id to avoid conflicts between parallel tests
    @port = 16000 + (self.object_id % 1000)
    @agent = Snmp::Agent::Playtime::Agent.new(port: @port)
    @agent_thread = Thread.new { @agent.start }
    sleep 1 # Give agent time to start
  end

  def teardown
    @agent.stop if @agent
    @agent_thread.join(2) if @agent_thread
  end

  def test_agent_starts_on_specified_port
    assert @agent.running
    assert_equal @port, @agent.port
  end

  def test_agent_responds_to_system_descr
    SNMP::Manager.open(host: 'localhost', port: @port, version: :SNMPv2c) do |manager|
      response = manager.get([Snmp::Agent::Playtime::Agent::SYSTEM_DESCR_OID])
      assert_equal 1, response.varbind_list.size

      varbind = response.varbind_list.first
      assert_includes varbind.value.to_s, "SNMP Agent Playtime"
    end
  end

  def test_agent_responds_to_system_uptime
    SNMP::Manager.open(host: 'localhost', port: @port, version: :SNMPv2c) do |manager|
      response = manager.get([Snmp::Agent::Playtime::Agent::SYSTEM_UPTIME_OID])
      assert_equal 1, response.varbind_list.size

      varbind = response.varbind_list.first
      assert_kind_of SNMP::TimeTicks, varbind.value
      assert varbind.value.to_i >= 0
    end
  end

  def test_agent_responds_to_system_name
    SNMP::Manager.open(host: 'localhost', port: @port, version: :SNMPv2c) do |manager|
      response = manager.get([Snmp::Agent::Playtime::Agent::SYSTEM_NAME_OID])
      assert_equal 1, response.varbind_list.size

      varbind = response.varbind_list.first
      refute_empty varbind.value.to_s
    end
  end

  def test_agent_responds_to_random_number_oid
    SNMP::Manager.open(host: 'localhost', port: @port, version: :SNMPv2c) do |manager|
      response = manager.get([Snmp::Agent::Playtime::Agent::RANDOM_NUMBER_OID])
      assert_equal 1, response.varbind_list.size

      varbind = response.varbind_list.first
      value = varbind.value.to_i
      assert value >= 0
      assert value <= 1000
    end
  end

  def test_random_number_changes_between_requests
    values = []

    SNMP::Manager.open(host: 'localhost', port: @port, version: :SNMPv2c) do |manager|
      10.times do
        response = manager.get([Snmp::Agent::Playtime::Agent::RANDOM_NUMBER_OID])
        values << response.varbind_list.first.value.to_i
      end
    end

    # With 10 requests for random numbers 0-1000, extremely unlikely all are same
    refute_equal 1, values.uniq.size, "All random numbers were identical"
  end

  def test_agent_handles_getnext_request
    SNMP::Manager.open(host: 'localhost', port: @port, version: :SNMPv2c) do |manager|
      # GetNext on base OID should return first available OID
      response = manager.get_next(['1.3.6.1.2.1.1'])
      assert_equal 1, response.varbind_list.size

      varbind = response.varbind_list.first
      oid_str = varbind.name.to_s
      # Accept both numeric and symbolic OID formats
      assert(
        oid_str == Snmp::Agent::Playtime::Agent::SYSTEM_DESCR_OID || oid_str.include?('sysDescr'),
        "Expected sysDescr OID, got #{oid_str}"
      )
    end
  end

  def test_agent_handles_multiple_oids_in_single_request
    oids = [
      Snmp::Agent::Playtime::Agent::SYSTEM_DESCR_OID,
      Snmp::Agent::Playtime::Agent::RANDOM_NUMBER_OID
    ]

    SNMP::Manager.open(host: 'localhost', port: @port, version: :SNMPv2c) do |manager|
      response = manager.get(oids)
      assert_equal 2, response.varbind_list.size
    end
  end
end
