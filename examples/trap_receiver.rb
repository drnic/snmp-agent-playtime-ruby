#!/usr/bin/env ruby
require 'snmp'

puts "Starting trap listener on port 16162..."

trap_listener = SNMP::TrapListener.new(port: 16162) do |manager|
  manager.on_trap_default do |trap|
    puts "\n=== Trap Received ==="
    puts "Source: #{trap.source_ip}"
    puts "Timestamp: #{Time.now}"
    puts "Variables:"
    trap.varbind_list.each do |vb|
      puts "  #{vb.name} = #{vb.value}"
    end
    puts "===================="
  end
end

trap_listener.join
