# frozen_string_literal: true

require 'spec_helper'

describe 'ferm::chain' do
  let(:title) { 'DOCKER-USER' }

  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }
      let(:pre_condition) { 'include ferm' }

      context 'without the ferm class' do
        let(:pre_condition) { '' }

        it { is_expected.to compile.and_raise_error(%r{must include the ferm base class}) }
      end

      context 'with default parameters' do
        it { is_expected.to compile.with_all_deps }
        it { expect(rendered_content('/etc/ferm/puppet-preflight/rules.d/00-DOCKER-USER.conf')).to eq("# Managed by Puppet: Ferm::Chain[DOCKER-USER]\ndomain (ip ip6) table filter chain DOCKER-USER;\n") }

        it 'creates the chain', :ferm do
          rules = expect_valid_for_ferm
          expect(rules['ip']).to include(':DOCKER-USER - [0:0]')
          expect(rules['ip6']).to include(':DOCKER-USER - [0:0]')
        end
      end

      context 'with a policy' do
        let(:title) { 'nat-postrouting' }
        let(:params) { { domain: 'ip', table: 'nat', chain: 'POSTROUTING', policy: 'ACCEPT', description: 'NAT' } }

        it { expect(rendered_content('/etc/ferm/puppet-preflight/rules.d/00-nat-postrouting.conf')).to eq("# Managed by Puppet: Ferm::Chain[nat-postrouting]\n# NAT\ndomain ip table nat chain POSTROUTING policy ACCEPT;\n") }
        it('is accepted by ferm', :ferm) { expect(expect_valid_for_ferm['ip']).to include('*nat', ':POSTROUTING ACCEPT [0:0]') }
      end

      context 'with preserved chains' do
        let(:title) { 'docker' }
        let(:params) { { chain: %w[DOCKER DOCKER-ISOLATION-STAGE-1], preserve: true, order: 1 } }

        it { expect(rendered_content('/etc/ferm/puppet-preflight/rules.d/01-docker.conf')).to match(%r{^domain \(ip ip6\) table filter chain \(DOCKER DOCKER-ISOLATION-STAGE-1\) @preserve;$}) }
        it('is accepted by ferm', :ferm) { expect(expect_valid_for_ferm['ip']).to include(':DOCKER - [0:0]', ':DOCKER-ISOLATION-STAGE-1 - [0:0]') }
      end

      context 'when absent' do
        let(:params) { { ensure: 'absent' } }

        it { is_expected.to contain_file('/etc/ferm/puppet-preflight/rules.d/00-DOCKER-USER.conf').with_ensure('absent') }
      end

      context 'with a policy on a user-defined chain' do
        let(:params) { { policy: 'DROP' } }

        it { is_expected.to compile.and_raise_error(%r{only the built-in chains of the filter table have a policy, not DOCKER-USER}) }
      end

      context 'with a policy on a chain another table lacks' do
        let(:params) { { table: 'raw', chain: 'INPUT', policy: 'ACCEPT' } }

        it { is_expected.to compile.and_raise_error(%r{built-in chains of the raw table}) }
      end

      context 'with both a policy and preserve' do
        let(:params) { { chain: 'INPUT', policy: 'DROP', preserve: true } }

        it { is_expected.to compile.and_raise_error(%r{policy and preserve are exclusive}) }
      end

      context 'with a name iptables rejects' do
        let(:title) { 'A-CHAIN-NAME-LONGER-THAN-28-CHARACTERS' }

        it { is_expected.to compile.and_raise_error(%r{chain}) }
      end
    end
  end
end
