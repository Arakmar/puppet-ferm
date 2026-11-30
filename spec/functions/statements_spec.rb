# frozen_string_literal: true

require 'spec_helper'

describe 'ferm::statements' do
  it { is_expected.to run.with_params('proto tcp dport 22 ACCEPT').and_return(['proto tcp dport 22 ACCEPT;']) }
  it { is_expected.to run.with_params(["  policy ACCEPT;\n", 'MASQUERADE']).and_return(['policy ACCEPT;', 'MASQUERADE;']) }
  it { is_expected.to run.with_params("proto tcp {\n    dport 22 ACCEPT;\n}\n").and_return(["proto tcp {\n    dport 22 ACCEPT;\n}"]) }
  it { is_expected.to run.with_params(' ').and_raise_error(ArgumentError) }
end
