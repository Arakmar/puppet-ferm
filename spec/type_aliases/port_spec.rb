# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Port' do
  it { is_expected.to allow_values(22, 0, 65_535, '8080', '6800:7300', '1024:', ':1023', 'https', 'http-alt') }
  it { is_expected.not_to allow_values(65_536, -1, ':', '80,443', '80 443', '', 'HTTPS') }
end
