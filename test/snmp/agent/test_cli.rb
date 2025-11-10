require "test_helper"
require "snmp/agent/playtime/cli"

class TestCLI < Minitest::Test
  def test_default_options
    cli = Snmp::Agent::Playtime::CLI.new([])
    options = cli.instance_variable_get(:@options)

    assert_equal 16161, options[:port]
    assert_equal [], options[:trap_targets]
    assert_equal 15, options[:trap_interval]
  end

  def test_custom_port_option
    cli = Snmp::Agent::Playtime::CLI.new(['--port', '9999'])
    cli.send(:parse_options)
    options = cli.instance_variable_get(:@options)

    assert_equal 9999, options[:port]
  end

  def test_short_port_option
    cli = Snmp::Agent::Playtime::CLI.new(['-p', '8888'])
    cli.send(:parse_options)
    options = cli.instance_variable_get(:@options)

    assert_equal 8888, options[:port]
  end

  def test_trap_target_option
    cli = Snmp::Agent::Playtime::CLI.new(['--trap-target', 'localhost:162'])
    cli.send(:parse_options)
    options = cli.instance_variable_get(:@options)

    assert_equal ['localhost:162'], options[:trap_targets]
  end

  def test_multiple_trap_targets
    cli = Snmp::Agent::Playtime::CLI.new([
      '--trap-target', 'host1:162',
      '--trap-target', 'host2:163'
    ])
    cli.send(:parse_options)
    options = cli.instance_variable_get(:@options)

    assert_equal ['host1:162', 'host2:163'], options[:trap_targets]
  end

  def test_trap_interval_option
    cli = Snmp::Agent::Playtime::CLI.new(['--trap-interval', '30'])
    cli.send(:parse_options)
    options = cli.instance_variable_get(:@options)

    assert_equal 30, options[:trap_interval]
  end

  def test_validates_port_range
    cli = Snmp::Agent::Playtime::CLI.new(['--port', '99999'])
    cli.send(:parse_options)

    error = assert_raises(RuntimeError) do
      cli.send(:validate_options)
    end

    assert_includes error.message, "Port must be between"
  end

  def test_validates_port_too_low
    cli = Snmp::Agent::Playtime::CLI.new(['--port', '0'])
    cli.send(:parse_options)

    error = assert_raises(RuntimeError) do
      cli.send(:validate_options)
    end

    assert_includes error.message, "Port must be between"
  end

  def test_validates_positive_trap_interval
    cli = Snmp::Agent::Playtime::CLI.new(['--trap-interval', '-5'])
    cli.send(:parse_options)

    error = assert_raises(RuntimeError) do
      cli.send(:validate_options)
    end

    assert_includes error.message, "Trap interval must be positive"
  end

  def test_validates_trap_target_format
    cli = Snmp::Agent::Playtime::CLI.new(['--trap-target', 'localhost:99999'])
    cli.send(:parse_options)

    error = assert_raises(RuntimeError) do
      cli.send(:validate_options)
    end

    assert_includes error.message, "Invalid"
  end

  def test_help_option_exits
    # Capture stdout
    original_stdout = $stdout
    $stdout = StringIO.new

    begin
      cli = Snmp::Agent::Playtime::CLI.new(['--help'])
      assert_raises(SystemExit) do
        cli.send(:parse_options)
      end

      output = $stdout.string
      assert_includes output, "Usage:"
      assert_includes output, "--port"
      assert_includes output, "--trap-target"
    ensure
      $stdout = original_stdout
    end
  end

  def test_version_option_exits
    # Capture stdout
    original_stdout = $stdout
    $stdout = StringIO.new

    begin
      cli = Snmp::Agent::Playtime::CLI.new(['--version'])
      assert_raises(SystemExit) do
        cli.send(:parse_options)
      end

      output = $stdout.string
      assert_includes output, "snmp-agent-playtime version"
      assert_includes output, Snmp::Agent::Playtime::VERSION
    ensure
      $stdout = original_stdout
    end
  end
end
