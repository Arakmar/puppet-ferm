# frozen_string_literal: true

require 'spec_helper'

describe 'ferm::variable' do
  let(:title) { 'LAN' }

  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }
      let(:pre_condition) { 'include ferm' }

      context 'without the ferm class' do
        let(:pre_condition) { '' }
        let(:params) { { value: 'eth0' } }

        it { is_expected.to compile.and_raise_error(%r{must include the ferm base class}) }
      end

      context 'with a list' do
        let(:params) { { value: ['192.0.2.0/24', '2001:db8::/64'], description: 'The LAN' } }

        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_file('/etc/ferm/puppet-preflight/definitions.d/50-LAN.conf').that_comes_before('Exec[ferm-preflight]') }
        it { expect(rendered_content('/etc/ferm/puppet-preflight/definitions.d/50-LAN.conf')).to eq("# Managed by Puppet: Ferm::Variable[LAN]\n# The LAN\n@def $LAN = (192.0.2.0/24 2001:db8::/64);\n") }
      end

      context 'used by a rule' do
        let(:pre_condition) do
          <<~PUPPET
            include ferm
            ferm::rule { 'nrpe':
              saddr  => '$LAN',
              proto  => 'tcp',
              dport  => 5666,
              action => 'ACCEPT',
            }
          PUPPET
        end
        let(:params) { { value: ['192.0.2.0/24', '2001:db8::/64'] } }

        it 'is accepted by ferm', :ferm do
          rules = expect_valid_for_ferm
          expect(rules['ip']).to include('-A INPUT --source 192.0.2.0/24 --protocol tcp --dport 5666 --jump ACCEPT')
          expect(rules['ip6']).to include('-A INPUT --source 2001:db8::/64 --protocol tcp --dport 5666 --jump ACCEPT')
        end

        context 'with an empty list' do
          let(:params) { { value: [] } }

          it { expect(rendered_content('/etc/ferm/puppet-preflight/definitions.d/50-LAN.conf')).to match(%r{^@def \$LAN = \(\);$}) }
          it('makes ferm write no rule', :ferm) { expect(expect_valid_for_ferm['ip'].grep(%r{5666})).to be_empty }
        end
      end

      context 'with another name and a single value' do
        let(:title) { 'wan interface' }
        let(:params) { { variable: 'WAN', value: 'eth0', order: 10 } }

        it { expect(rendered_content('/etc/ferm/puppet-preflight/definitions.d/10-wan_interface.conf')).to match(%r{^@def \$WAN = eth0;$}) }
      end

      context 'with a value ferm would read as several' do
        let(:params) { { value: 'eth0 eth1' } }

        it { is_expected.to compile.and_raise_error(%r{value}) }
      end

      context 'with a name ferm rejects' do
        let(:title) { 'lan-hosts' }
        let(:params) { { value: 'eth0' } }

        it { is_expected.to compile.and_raise_error(%r{variable}) }
      end
    end
  end
end
