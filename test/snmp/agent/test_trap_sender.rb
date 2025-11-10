require "test_helper"
require "snmp/agent/playtime/agent"
require "snmp/agent/playtime/trap_sender"
require "timeout"

class TestTrapSender < Minitest::Test
  def setup
    # Use unique ports based on object_id to avoid conflicts
    @agent_port = 17000 + (self.object_id % 500)
    @trap_port = 18000 + (self.object_id % 500)
    @agent = Snmp::Agent::Playtime::Agent.new(port: @agent_port)
    @targets = [
      { host: 'localhost', port: @trap_port }
    ]
    @received_traps = []
    @trap_listener = nil
  end

  def teardown
    @trap_listener&.kill if @trap_listener
  end

  def test_parse_target_with_port
    target = Snmp::Agent::Playtime::TrapSender.parse_target("192.168.1.100:162")
    assert_equal "192.168.1.100", target[:host]
    assert_equal 162, target[:port]
  end

  def test_parse_target_without_port
    target = Snmp::Agent::Playtime::TrapSender.parse_target("192.168.1.100")
    assert_equal "192.168.1.100", target[:host]
    assert_equal 162, target[:port]
  end

  def test_trap_sender_initializes_with_targets
    sender = Snmp::Agent::Playtime::TrapSender.new(
      targets: @targets,
      interval: 15,
      agent: @agent
    )

    assert_equal @targets, sender.targets
    assert_equal 15, sender.interval
    refute sender.running
  end

  def test_trap_sender_starts_and_stops
    sender = Snmp::Agent::Playtime::TrapSender.new(
      targets: @targets,
      interval: 15,
      agent: @agent
    )

    sender.start
    assert sender.running

    sender.stop
    refute sender.running
  end

  def test_trap_sender_sends_traps
    start_trap_listener

    sender = Snmp::Agent::Playtime::TrapSender.new(
      targets: @targets,
      interval: 1, # Short interval for testing
      agent: @agent
    )

    sender.start

    # Wait for at least one trap
    Timeout.timeout(3) do
      sleep 0.1 until @received_traps.any?
    end

    sender.stop

    assert @received_traps.size >= 1, "Should have received at least one trap"

    # Verify trap content
    trap = @received_traps.first
    assert trap, "Trap should not be nil"

    # Find the random number varbind (handles both numeric and symbolic OID formats)
    random_varbind = trap.varbind_list.find do |vb|
      oid_str = vb.name.to_s
      oid_str == '1.3.6.1.2.1.999.1.0' || oid_str.include?('mib-2.999.1.0')
    end
    assert random_varbind, "Trap should contain random number OID"

    value = random_varbind.value.to_i
    assert value >= 0, "Random number should be >= 0"
    assert value <= 1000, "Random number should be <= 1000"
  end

  def test_trap_sender_respects_interval
    start_trap_listener

    sender = Snmp::Agent::Playtime::TrapSender.new(
      targets: @targets,
      interval: 2,
      agent: @agent
    )

    sender.start

    # Wait for at least 2 traps
    Timeout.timeout(6) do
      sleep 0.1 until @received_traps.size >= 2
    end

    sender.stop

    assert @received_traps.size >= 2, "Should have received at least two traps"
  end

  private

  def start_trap_listener
    @trap_listener = Thread.new do
      trap_listener = SNMP::TrapListener.new(port: @trap_port, host: '0.0.0.0') do |manager|
        manager.on_trap_default do |trap|
          @received_traps << trap
        end
      end
      trap_listener.join
    end

    # Give listener time to start
    sleep 0.5
  end
end
