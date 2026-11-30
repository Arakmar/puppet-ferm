# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::Action' do
  it { is_expected.to allow_values('ACCEPT', 'DROP', 'REJECT', 'RETURN', 'NOTRACK', 'MASQUERADE', 'LOG', 'DOCKER-USER') }
  it { is_expected.not_to allow_values('DNAT to 192.0.2.1', 'jump X', '', nil) }
end
