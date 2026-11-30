# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::VariableReference' do
  it { is_expected.to allow_values('$LAN', '$_x1') }
  it { is_expected.not_to allow_values('LAN', '$', '$1x', '$a b') }
end
