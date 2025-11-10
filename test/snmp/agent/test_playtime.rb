# frozen_string_literal: true

require "test_helper"

class Snmp::Agent::TestPlaytime < Minitest::Test
  def test_that_it_has_a_version_number
    refute_nil ::Snmp::Agent::Playtime::VERSION
  end

  def test_module_loads_correctly
    assert_kind_of Module, Snmp::Agent::Playtime
  end
end
