# frozen_string_literal: true

require 'spec_helper'

describe 'ferm::list' do
  it { is_expected.to run.with_params('eth0').and_return('eth0') }
  it { is_expected.to run.with_params(22).and_return('22') }
  it { is_expected.to run.with_params(['eth0']).and_return('eth0') }
  it { is_expected.to run.with_params(['eth0', 'eth1', 443]).and_return('(eth0 eth1 443)') }
  it { is_expected.to run.with_params([]).and_return('()') }
  it { is_expected.to run.with_params({ 'a' => 'b' }).and_raise_error(ArgumentError) }
end
