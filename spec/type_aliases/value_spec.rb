# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Value' do
  it { is_expected.to allow_values(443, '192.0.2.0/24', 'eth0', '$LAN', '2001:db8::/32') }
  it { is_expected.not_to allow_values('', 'a b', 'a;b', "a'b", '(a)', '#a', 1.5, nil) }
end
