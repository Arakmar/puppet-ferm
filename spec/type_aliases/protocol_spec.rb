# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Protocol' do
  it { is_expected.to allow_values('tcp', 'udp', 'ipv6-icmp', 'vrrp', 0, 112, 255) }
  it { is_expected.not_to allow_values(256, -1, 'TCP', 'tcp udp', '') }
end
