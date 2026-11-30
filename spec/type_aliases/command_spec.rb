# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Command' do
  it { is_expected.to allow_values('ipset restore -file /etc/ipset.conf', 'logger "$FERM"') }
  it { is_expected.not_to allow_values('', "echo 'x'", "a\nb") }
end
