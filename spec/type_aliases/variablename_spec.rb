# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::VariableName' do
  it { is_expected.to allow_values('LAN', '_x1', 'trusted_hosts') }
  it { is_expected.not_to allow_values('$LAN', '1LAN', 'lan-hosts', '') }
end
