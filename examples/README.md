# Examples

This directory contains example configuration files and scripts for working with the SNMP agent.

## Files

### trapd.conf
Configuration file for `snmptrapd` (the net-snmp trap receiver daemon).

**Usage:**
```bash
# For non-privileged port
snmptrapd -f -Lo -c examples/trapd.conf udp:127.0.0.1:16162

# For standard port 162 (requires sudo)
sudo snmptrapd -f -Lo -c examples/trapd.conf udp:127.0.0.1:162
```

### trap_receiver.rb
Ruby script that listens for SNMP traps using the Ruby SNMP library.

Configured to listen on port 16162 by default (no sudo required).

**Usage:**
```bash
# Start the trap receiver
ruby examples/trap_receiver.rb

# Or make it executable and run directly
chmod +x examples/trap_receiver.rb
./examples/trap_receiver.rb
```

To use standard port 162, edit the script and change:
```ruby
trap_listener = SNMP::TrapListener.new(port: 16162) do |manager|
```
to:
```ruby
trap_listener = SNMP::TrapListener.new(port: 162) do |manager|
```
Then run with sudo:
```bash
sudo ruby examples/trap_receiver.rb
```

## Quick Start

**Option 1: Using snmptrapd**
```bash
# Terminal 1
snmptrapd -f -Lo -c examples/trapd.conf udp:127.0.0.1:16162

# Terminal 2
bundle exec exe/snmp-agent-playtime -t 127.0.0.1:16162
```

**Option 2: Using Ruby trap receiver**
```bash
# Terminal 1
ruby examples/trap_receiver.rb

# Terminal 2
bundle exec exe/snmp-agent-playtime -t 127.0.0.1:16162
```
