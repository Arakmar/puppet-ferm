# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Table' do
  it { is_expected.to allow_values('filter', 'nat', 'mangle', 'raw', 'security') }
  it { is_expected.not_to allow_values('broute', 'Filter', nil) }
end
