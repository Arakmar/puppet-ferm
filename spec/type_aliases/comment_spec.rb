# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Comment' do
  it { is_expected.to allow_values('Web server', 'Règles torrent: ports') }
  it { is_expected.not_to allow_values('', ' ', "a\nb", "a\r") }
end
