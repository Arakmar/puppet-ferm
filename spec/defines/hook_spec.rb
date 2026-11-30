# frozen_string_literal: true

require 'spec_helper'

describe 'ferm::hook' do
  let(:title) { 'ipset' }

  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }
      let(:pre_condition) { 'include ferm' }

      context 'without the ferm class' do
        let(:pre_condition) { '' }
        let(:params) { { type: 'pre', command: 'true' } }

        it { is_expected.to compile.and_raise_error(%r{must include the ferm base class}) }
      end

      context 'with a command' do
        let(:params) { { type: 'pre', command: 'ipset restore -exist -file /etc/ipset.conf', order: '01' } }

        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_file('/etc/ferm/puppet-preflight/definitions.d/01-ipset.conf').that_comes_before('Exec[ferm-preflight]') }
        it { expect(rendered_content('/etc/ferm/puppet-preflight/definitions.d/01-ipset.conf')).to eq("# Managed by Puppet: Ferm::Hook[ipset]\n@hook pre 'ipset restore -exist -file /etc/ipset.conf';\n") }

        it('is accepted by ferm', :ferm) { expect_valid_for_ferm }
      end

      context 'when checked' do
        let(:marker) { File.join(Dir.tmpdir, "ferm-hook-#{Process.pid}") }
        let(:params) { { type: 'pre', command: "touch #{marker}" } }

        it 'is not run', :ferm do
          expect_valid_for_ferm
          expect(File).not_to exist(marker)
        end
      end

      %w[post flush].each do |type|
        context "as a #{type} hook" do
          let(:params) { { type: type, command: 'logger -t ferm "rules $FERM_STATE"' } }

          it { expect(rendered_content('/etc/ferm/puppet-preflight/definitions.d/50-ipset.conf')).to match(%r{^@hook #{type} 'logger -t ferm "rules \$FERM_STATE"';$}) }
          it('is accepted by ferm', :ferm) { expect_valid_for_ferm }
        end
      end

      context 'with a single quote' do
        let(:params) { { type: 'post', command: "echo 'loaded'" } }

        it { is_expected.to compile.and_raise_error(%r{command}) }
      end

      context 'with an unknown type' do
        let(:params) { { type: 'start', command: 'true' } }

        it { is_expected.to compile.and_raise_error(%r{type}) }
      end
    end
  end
end
