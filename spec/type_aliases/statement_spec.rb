# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Statement' do
  it { is_expected.to allow_values('ACCEPT', "proto tcp {\n    dport 22 ACCEPT;\n}") }
  it { is_expected.not_to allow_values('', ' ', "\n") }
end
