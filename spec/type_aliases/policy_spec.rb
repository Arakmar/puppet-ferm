# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Policy' do
  it { is_expected.to allow_values('ACCEPT', 'DROP') }
  it { is_expected.not_to allow_values('REJECT', 'accept', nil) }
end
