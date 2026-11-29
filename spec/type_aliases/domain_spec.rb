# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Domain' do
  it { is_expected.to allow_values('ip', 'ip6') }
  it { is_expected.not_to allow_values('ip ip6', 'IP', 'eb', '', nil) }
end
