# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Interface' do
  it { is_expected.to allow_values('eth0', 'br-+', 'enp3s0f1.100', 'wg0', 'a' * 15, '$WAN') }
  it { is_expected.not_to allow_values('', 'a' * 16, 'eth0 eth1', 'eth/0', '+') }
end
