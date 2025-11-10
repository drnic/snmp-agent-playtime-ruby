# Snmp::Agent::Playtime

A Ruby SNMP agent that serves both standard system OIDs and a custom OID for random number generation. Perfect for testing SNMP monitoring tools, learning SNMP, or prototyping custom SNMP integrations.

## Features

- 🎯 **SNMP Agent**: Responds to SNMP GET and GETNEXT requests over UDP
- 📊 **Standard System OIDs**: Provides sysDescr, sysUpTime, sysContact, sysName, and sysLocation
- 🎲 **Custom Random Number OID**: Returns a random integer (0-1000) at OID `1.3.6.1.2.1.999.1.0`
- 📡 **SNMP Trap Sender**: Sends periodic SNMPv2c traps with the random number value
- ⚙️ **Configurable**: Customizable port, trap targets, and trap intervals
- 📚 **MIB Included**: Ships with a MIB file for the custom OID

## Quick Start

```bash
# Install dependencies
bundle install

# Start the agent (default port 16161)
./exe/snmp-agent-playtime

# In another terminal, query the random number
snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.999.1.0
# Output: SNMPv2-SMI::mib-2.999.1.0 = INTEGER: 742

# Query again to see a different random number
snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.999.1.0
# Output: SNMPv2-SMI::mib-2.999.1.0 = INTEGER: 289
```

## Installation

### From Source

```bash
# Clone the repository
git clone https://github.com/[USERNAME]/snmp-agent-playtime.git
cd snmp-agent-playtime

# Install dependencies
bundle install
```

### As a Gem

```bash
# Build and install
gem build snmp-agent-playtime.gemspec
gem install snmp-agent-playtime-*.gem
```

## Usage

### Basic Usage (Agent Only)

Start the agent on the default port (16161):

```bash
./exe/snmp-agent-playtime
```

### Custom Port

Start the agent on a specific port:

```bash
./exe/snmp-agent-playtime --port 9999
```

### With Trap Sending

Send traps every 15 seconds (default) to a trap receiver:

```bash
./exe/snmp-agent-playtime --trap-target localhost:162
```

### Multiple Trap Targets

Send traps to multiple receivers:

```bash
./exe/snmp-agent-playtime \
  --trap-target 192.168.1.100:162 \
  --trap-target monitoring.example.com:162
```

### Custom Trap Interval

Send traps every 30 seconds:

```bash
./exe/snmp-agent-playtime \
  --trap-target localhost:162 \
  --trap-interval 30
```

### All Options

```bash
./exe/snmp-agent-playtime \
  --port 16161 \
  --trap-target localhost:162 \
  --trap-interval 10
```

### Command-Line Options

- `-p, --port PORT` - Agent listening port (default: 16161)
- `-t, --trap-target TARGET` - Trap target in format HOST[:PORT] (default port: 162, repeatable)
- `-i, --trap-interval SECONDS` - Trap emission interval in seconds (default: 15)
- `-h, --help` - Show help message
- `-v, --version` - Show version

## Querying the Agent

### Using snmpget

Query standard system OIDs:

```bash
# System description
snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.1.1.0
# SNMPv2-MIB::sysDescr.0 = STRING: SNMP Agent Playtime - Ruby SNMP Agent with Random Number Generator

# System uptime
snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.1.3.0
# SNMPv2-MIB::sysUpTime.0 = Timeticks: (12345) 0:02:03.45

# System name
snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.1.5.0
# SNMPv2-MIB::sysName.0 = STRING: your-hostname

# System contact
snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.1.4.0
# SNMPv2-MIB::sysContact.0 = STRING: admin@localhost

# System location
snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.1.6.0
# SNMPv2-MIB::sysLocation.0 = STRING: Local Machine
```

Query the custom random number OID:

```bash
snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.999.1.0
# SNMPv2-SMI::mib-2.999.1.0 = INTEGER: 742

# Query multiple times to see different random values
for i in {1..5}; do
  snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.999.1.0
done
# SNMPv2-SMI::mib-2.999.1.0 = INTEGER: 142
# SNMPv2-SMI::mib-2.999.1.0 = INTEGER: 891
# SNMPv2-SMI::mib-2.999.1.0 = INTEGER: 523
# SNMPv2-SMI::mib-2.999.1.0 = INTEGER: 67
# SNMPv2-SMI::mib-2.999.1.0 = INTEGER: 934
```

### Using snmpwalk

Walk all available OIDs:

```bash
snmpwalk -v2c -c public localhost:16161 1.3.6.1.2.1
# SNMPv2-MIB::sysDescr.0 = STRING: SNMP Agent Playtime - Ruby SNMP Agent with Random Number Generator
# SNMPv2-MIB::sysUpTime.0 = Timeticks: (45678) 0:07:36.78
# SNMPv2-MIB::sysContact.0 = STRING: admin@localhost
# SNMPv2-MIB::sysName.0 = STRING: your-hostname
# SNMPv2-MIB::sysLocation.0 = STRING: Local Machine
# SNMPv2-SMI::mib-2.999.1.0 = INTEGER: 456
```

### Using snmpgetnext

Test GETNEXT functionality:

```bash
snmpgetnext -v2c -c public localhost:16161 1.3.6.1.2.1.1
# SNMPv2-MIB::sysDescr.0 = STRING: SNMP Agent Playtime - Ruby SNMP Agent with Random Number Generator
```

## Working with Traps

### Sending Traps

Start the agent with trap targets to enable trap emission:

```bash
# Send traps every 15 seconds (default) to localhost:162
./exe/snmp-agent-playtime --trap-target localhost:162
```

Agent output will show:
```
SNMP Agent started on port 16161
System OIDs available: sysDescr, sysUpTime, sysContact, sysName, sysLocation
Custom OID: 1.3.6.1.2.1.999.1.0 (random number 0-1000)
Trap sender started - sending to 1 target(s) every 15s
  - localhost:162
```

### Receiving Traps

#### Option 1: Using snmptrapd (Recommended)

A sample snmptrapd configuration file is provided in `examples/trapd.conf`:

```bash
authCommunity   log,execute,net   public
disableAuthorization   yes
```

Start snmptrapd on a non-privileged port (e.g., 16162):

```bash
# Terminal 1: Start the trap receiver
snmptrapd -f -Lo -c examples/trapd.conf udp:127.0.0.1:16162
```

In another terminal, start the agent with trap sending enabled:

```bash
# Terminal 2: Start the agent
bundle exec exe/snmp-agent-playtime -t 127.0.0.1:16162
```

Agent output:
```text
SNMP Agent started on port 16161
System OIDs available: sysDescr, sysUpTime, sysContact, sysName, sysLocation
Custom OID: 1.3.6.1.2.1.999.1.0 (random number 0-1000)
Trap sender started - sending to 1 target(s) every 15s
  - 127.0.0.1:16162
```

Trap receiver output (every 15 seconds):
```text
2025-11-10 12:34:56 localhost [UDP: [127.0.0.1]:51234]:
SNMPv2-MIB::sysUpTime.0 = Timeticks: (45678) 0:07:36.78
SNMPv2-MIB::snmpTrapOID.0 = OID: SNMPv2-SMI::mib-2.999.2.1
SNMPv2-SMI::mib-2.999.1.0 = INTEGER: 742
```

**Using standard port 162:**

If you want to use the standard SNMP trap port (162), you'll need root privileges:

```bash
# Start snmptrapd on standard port 162 (requires sudo)
sudo snmptrapd -f -Lo -c examples/trapd.conf udp:127.0.0.1:162

# In another terminal, start the agent
bundle exec exe/snmp-agent-playtime -t 127.0.0.1:162
```

#### Option 2: Using Ruby SNMP Library

A sample Ruby trap receiver is provided in `examples/trap_receiver.rb` (configured for port 16162). Run it with:

```bash
# Terminal 1: Start the Ruby trap receiver
ruby examples/trap_receiver.rb

# Terminal 2: Start the agent
bundle exec exe/snmp-agent-playtime -t 127.0.0.1:16162
```

Output from trap receiver:
```text
Starting trap listener on port 16162...

=== Trap Received ===
Source: 127.0.0.1
Timestamp: 2024-01-15 10:30:00 -0800
Variables:
  SNMPv2-MIB::sysUpTime.0 = 00:07:36.78
  SNMPv2-MIB::snmpTrapOID.0 = SNMPv2-SMI::mib-2.999.2.1
  SNMPv2-SMI::mib-2.999.1.0 = 742
====================
```

**Using standard port 162:**

To use the standard SNMP trap port, edit `examples/trap_receiver.rb` and change the port to 162, then run with sudo:

```bash
# Edit line 6 to use port 162:
# trap_listener = SNMP::TrapListener.new(port: 162) do |manager|

sudo ruby examples/trap_receiver.rb
bundle exec exe/snmp-agent-playtime -t 127.0.0.1:162
```

### Send Traps to Multiple Targets

```bash
./exe/snmp-agent-playtime \
  --trap-target localhost:162 \
  --trap-target 192.168.1.100:162 \
  --trap-target monitoring.example.com:1162
```

### Custom Trap Interval

```bash
# Send traps every 5 seconds
./exe/snmp-agent-playtime \
  --trap-target localhost:162 \
  --trap-interval 5

# Send traps every minute
./exe/snmp-agent-playtime \
  --trap-target localhost:162 \
  --trap-interval 60
```

## OID Reference

### Standard System OIDs

- `1.3.6.1.2.1.1.1.0` - sysDescr: System description
- `1.3.6.1.2.1.1.3.0` - sysUpTime: System uptime
- `1.3.6.1.2.1.1.4.0` - sysContact: System contact
- `1.3.6.1.2.1.1.5.0` - sysName: System name
- `1.3.6.1.2.1.1.6.0` - sysLocation: System location

### Custom OID

- `1.3.6.1.2.1.999.1.0` - randomNumber: Random integer (0-1000)

### MIB File

The MIB file is located at `lib/snmp/agent/playtime/PLAYTIME-MIB.txt` and can be loaded into MIB browsers or SNMP management tools.

## Complete Example Workflow

Here's a complete end-to-end example using the Ruby SNMP library for trap receiving. For an snmptrapd example, see the [Receiving Traps](#receiving-traps) section above.

**Terminal 1 - Start a trap receiver:**
```bash
# Use the provided example
ruby examples/trap_receiver.rb
```

**Terminal 2 - Start the SNMP agent:**
```bash
./exe/snmp-agent-playtime \
  --port 16161 \
  --trap-target localhost:16162 \
  --trap-interval 10
```

**Terminal 3 - Query the agent:**
```bash
# Get the random number
snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.999.1.0

# Get system info
snmpget -v2c -c public localhost:16161 1.3.6.1.2.1.1.1.0

# Walk all OIDs
snmpwalk -v2c -c public localhost:16161 1.3.6.1.2.1
```

## Testing

### Run the Test Suite

```bash
# Run all tests
rake test

# Run with verbose output
rake test TESTOPTS="--verbose"
```

### Run the Sanity Check

The sanity check script performs a comprehensive end-to-end test:

```bash
ruby test/sanity_check.rb
```

Output:
```
============================================================
SNMP Agent Playtime - Sanity Check
============================================================

Starting SNMP agent... ✓ PASS
Agent responds to standard system OIDs... ✓ PASS
Agent responds to custom random number OID... ✓ PASS
Random number values change between requests... ✓ PASS
Agent handles GETNEXT requests... ✓ PASS
Starting trap listener... ✓ PASS
Starting trap sender... ✓ PASS
Receiving traps... ✓ PASS
Traps contain valid random number... ✓ PASS
Clean shutdown... ✓ PASS

============================================================
Summary: 10/10 checks passed
============================================================
✓ All checks passed! Agent is working correctly.
```

The sanity check verifies:
1. Agent starts correctly
2. Responds to standard system OIDs (sysDescr, sysUpTime, etc.)
3. Responds to custom random number OID
4. Random numbers change between requests
5. GETNEXT requests work properly
6. Trap listener starts successfully
7. Trap sender starts successfully
8. Traps are received
9. Traps contain the correct random number value
10. Clean shutdown of all components

## Use Cases

### Testing SNMP Monitoring Tools

Use this agent to test your SNMP monitoring setup without deploying real infrastructure:

```bash
# Start agent on standard port
./exe/snmp-agent-playtime --port 161

# Configure your monitoring tool (Nagios, Zabbix, etc.) to poll:
# - Host: localhost
# - Port: 161
# - Community: public
# - OID: 1.3.6.1.2.1.999.1.0
```

### Learning SNMP

Perfect for learning SNMP concepts:
- GET and GETNEXT operations
- OID structure and navigation
- SNMPv2c traps
- MIB file structure

### Prototyping Custom SNMP Integrations

Use as a template for building custom SNMP agents:
- Fork and modify the agent to serve your own OIDs
- Customize the MIB file for your data
- Implement custom trap logic

### Load Testing

Generate SNMP traffic for load testing:

```bash
# Start multiple agents on different ports
for port in 16161 16162 16163 16164 16165; do
  ./exe/snmp-agent-playtime --port $port --trap-target localhost:162 &
done

# Poll all agents in a loop
for i in {1..1000}; do
  for port in 16161 16162 16163 16164 16165; do
    snmpget -v2c -c public localhost:$port 1.3.6.1.2.1.999.1.0
  done
done
```

## Troubleshooting

### Permission Denied on Port 161/162

Standard SNMP ports (161 for agent, 162 for traps) require root privileges:

```bash
# Option 1: Use a high port (> 1024) that doesn't require root
./exe/snmp-agent-playtime --port 16161

# Option 2: Run with sudo for standard port
sudo ./exe/snmp-agent-playtime --port 161
```

### Agent Not Responding to Queries

1. Check if the agent is running:
```bash
ps aux | grep snmp-agent-playtime
```

2. Verify the port is listening:
```bash
netstat -an | grep 16161
# or
lsof -i :16161
```

3. Test with verbose SNMP client output:
```bash
snmpget -v2c -c public -d localhost:16161 1.3.6.1.2.1.1.1.0
```

### Traps Not Being Received

1. Ensure trap receiver is listening before starting the agent
2. Check firewall rules allow UDP traffic on the trap port
3. Verify trap target address is correct
4. Check trap receiver logs for errors

### Testing Without net-snmp Tools

If you don't have `snmpget`/`snmpwalk` installed, use the Ruby SNMP library:

```ruby
require 'snmp'

SNMP::Manager.open(host: 'localhost', port: 16161, version: :SNMPv2c) do |manager|
  response = manager.get(['1.3.6.1.2.1.999.1.0'])
  response.each_varbind { |vb| puts "#{vb.name} = #{vb.value}" }
end
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake test` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/[USERNAME]/snmp-agent-playtime. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/[USERNAME]/snmp-agent-playtime/blob/develop/CODE_OF_CONDUCT.md).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the Snmp::Agent::Playtime project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/[USERNAME]/snmp-agent-playtime/blob/develop/CODE_OF_CONDUCT.md).
