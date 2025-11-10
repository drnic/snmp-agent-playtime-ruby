require 'snmp'
require 'socket'

module Snmp
  module Agent
    module Playtime
      class Agent
        attr_reader :port, :running

        # Standard system OIDs
        SYSTEM_DESCR_OID = '1.3.6.1.2.1.1.1.0'
        SYSTEM_UPTIME_OID = '1.3.6.1.2.1.1.3.0'
        SYSTEM_CONTACT_OID = '1.3.6.1.2.1.1.4.0'
        SYSTEM_NAME_OID = '1.3.6.1.2.1.1.5.0'
        SYSTEM_LOCATION_OID = '1.3.6.1.2.1.1.6.0'

        # Custom OID for random number
        RANDOM_NUMBER_OID = '1.3.6.1.2.1.999.1.0'

        def initialize(port: 16161)
          @port = port
          @running = false
          @start_time = Time.now
          @socket = nil
        end

        def start
          @running = true
          @socket = UDPSocket.new
          @socket.bind('0.0.0.0', @port)

          puts "SNMP Agent started on port #{@port}"
          puts "System OIDs available: sysDescr, sysUpTime, sysContact, sysName, sysLocation"
          puts "Custom OID: #{RANDOM_NUMBER_OID} (random number 0-1000)"

          while @running
            begin
              data, addr = @socket.recvfrom(8192)
              handle_request(data, addr)
            rescue => e
              puts "Error handling request: #{e.message}" unless e.is_a?(IOError) && !@running
            end
          end
        end

        def stop
          @running = false
          @socket&.close
          puts "SNMP Agent stopped"
        end

        def random_number
          rand(0..1000)
        end

        private

        def handle_request(data, addr)
          begin
            message = SNMP::Message.decode(data)

            case message.pdu
            when SNMP::GetRequest
              response = handle_get_request(message)
            when SNMP::GetNextRequest
              response = handle_get_next_request(message)
            else
              # Unsupported request type
              return
            end

            if response
              @socket.send(response.encode, 0, addr[3], addr[1])
            end
          rescue => e
            # Log errors for debugging
            puts "Error handling request: #{e.class}: #{e.message}" if ENV['DEBUG']
            puts e.backtrace.first(5).join("\n") if ENV['DEBUG']
          end
        end

        def handle_get_request(message)
          varbinds = message.pdu.varbind_list.map do |vb|
            value = get_value_for_oid(vb.name.to_s)
            SNMP::VarBind.new(vb.name, value)
          end

          varbind_list = SNMP::VarBindList.new(varbinds)

          SNMP::Message.new(
            message.version,
            message.community,
            SNMP::Response.new(message.pdu.request_id, varbind_list)
          )
        end

        def handle_get_next_request(message)
          varbinds = message.pdu.varbind_list.map do |vb|
            next_oid, value = get_next_oid_and_value(vb.name.to_s)
            SNMP::VarBind.new(next_oid, value)
          end

          varbind_list = SNMP::VarBindList.new(varbinds)

          SNMP::Message.new(
            message.version,
            message.community,
            SNMP::Response.new(message.pdu.request_id, varbind_list)
          )
        end

        def get_value_for_oid(oid)
          case oid
          when SYSTEM_DESCR_OID
            SNMP::OctetString.new("SNMP Agent Playtime - Ruby SNMP Agent with Random Number Generator")
          when SYSTEM_UPTIME_OID
            uptime_centiseconds = ((Time.now - @start_time) * 100).to_i
            SNMP::TimeTicks.new(uptime_centiseconds)
          when SYSTEM_CONTACT_OID
            SNMP::OctetString.new("admin@localhost")
          when SYSTEM_NAME_OID
            SNMP::OctetString.new(Socket.gethostname)
          when SYSTEM_LOCATION_OID
            SNMP::OctetString.new("Local Machine")
          when RANDOM_NUMBER_OID
            SNMP::Integer.new(random_number)
          else
            SNMP::NoSuchObject
          end
        end

        def get_next_oid_and_value(oid)
          # Simplified GETNEXT - returns the next available OID in our tree
          oids = [
            SYSTEM_DESCR_OID,
            SYSTEM_UPTIME_OID,
            SYSTEM_CONTACT_OID,
            SYSTEM_NAME_OID,
            SYSTEM_LOCATION_OID,
            RANDOM_NUMBER_OID
          ].sort

          current_index = oids.index { |o| o > oid }

          if current_index
            next_oid = oids[current_index]
            [next_oid, get_value_for_oid(next_oid)]
          else
            # End of MIB
            [oid, SNMP::EndOfMibView]
          end
        end
      end
    end
  end
end
