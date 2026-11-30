# frozen_string_literal: true

require 'spec_helper'

describe 'ferm::indent' do
  it { is_expected.to run.with_params('ACCEPT;').and_return('    ACCEPT;') }
  it { is_expected.to run.with_params("a {\n    b;\n\n}").and_return("    a {\n        b;\n\n    }") }
end
