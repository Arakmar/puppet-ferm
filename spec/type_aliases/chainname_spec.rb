# frozen_string_literal: true

require 'spec_helper'

describe 'Ferm::ChainName' do
  it { is_expected.to allow_values('INPUT', 'DOCKER-USER', 'f2b-sshd', 'a.b_c', 'A' * 28) }
  it { is_expected.not_to allow_values('', '-x', 'A' * 29, 'two words', 'a;b') }
end
