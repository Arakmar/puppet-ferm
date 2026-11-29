# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Order' do
  it { is_expected.to allow_values(0, 5, 99, '00', '50', '99') }
  it { is_expected.not_to allow_values(100, -1, '5', '100', 'a1') }
end
