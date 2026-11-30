# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Address' do
  it { is_expected.to allow_values('192.0.2.1', '192.0.2.0/24', '2001:db8::1', '2001:db8::/32', 'localhost', 'backup.example.org', '$TRUSTED') }
  it { is_expected.not_to allow_values('', '192.0.2.0/24 10.0.0.0/8', '!192.0.2.1', '@ipfilter(x)', nil) }
end
