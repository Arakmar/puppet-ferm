# frozen_string_literal: true

require 'spec_helper'

describe 'ferm::rule' do
  let(:title) { 'web' }

  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }
      let(:group) { (facts[:os]['family'] == 'Debian') ? 'adm' : 'root' }
      let(:pre_condition) { 'include ferm' }

      context 'without the ferm class' do
        let(:pre_condition) { '' }
        let(:params) { { action: 'ACCEPT' } }

        it { is_expected.to compile.and_raise_error(%r{must include the ferm base class}) }
      end

      context 'with structured parameters' do
        let(:params) do
          {
            saddr: ['192.0.2.0/24', '2001:db8::/32'],
            interface: 'eth0',
            proto: 'tcp',
            dport: [80, 443],
            action: 'ACCEPT',
            description: 'Web server',
          }
        end

        it { is_expected.to compile.with_all_deps }

        it do
          is_expected.to contain_ferm__file('rules.d/50-web.conf').with_ensure('present')
          is_expected.to contain_file('/etc/ferm/puppet-preflight/rules.d/50-web.conf').with(group: group, mode: '0640').that_comes_before('Exec[ferm-preflight]')
          is_expected.to contain_file('/etc/ferm/rules.d/50-web.conf').that_requires('Exec[ferm-preflight]').that_comes_before('Class[ferm::service]')
        end

        it do
          expect(rendered_content('/etc/ferm/rules.d/50-web.conf')).to eq(<<~FERM)
            # Managed by Puppet: Ferm::Rule[web]
            # Web server
            domain (ip ip6) table filter chain INPUT {
                saddr (192.0.2.0/24 2001:db8::/32) interface eth0 proto tcp dport (80 443) ACCEPT;
            }
          FERM
        end

        it 'keeps each address in its domain', :ferm do
          rules = expect_valid_for_ferm
          expect(rules['ip']).to include(
            '-A INPUT --source 192.0.2.0/24 --in-interface eth0 --protocol tcp --dport 80 --jump ACCEPT',
            '-A INPUT --source 192.0.2.0/24 --in-interface eth0 --protocol tcp --dport 443 --jump ACCEPT',
          )
          expect(rules['ip6']).to include('-A INPUT --source 2001:db8::/32 --in-interface eth0 --protocol tcp --dport 443 --jump ACCEPT')
          expect(rules['ip'].grep(%r{2001:db8})).to be_empty
        end
      end

      context 'with raw statements' do
        let(:title) { 'masquerade' }
        let(:params) do
          {
            domain: 'ip',
            table: 'nat',
            chain: 'POSTROUTING',
            order: 5,
            rules: ['policy ACCEPT', "outerface eth0 MASQUERADE;\n"],
          }
        end

        it do
          expect(rendered_content('/etc/ferm/rules.d/05-masquerade.conf')).to eq(<<~FERM)
            # Managed by Puppet: Ferm::Rule[masquerade]
            domain ip table nat chain POSTROUTING {
                policy ACCEPT;
                outerface eth0 MASQUERADE;
            }
          FERM
        end

        it 'is accepted by ferm', :ferm do
          rules = expect_valid_for_ferm
          expect(rules['ip']).to include('*nat', ':POSTROUTING ACCEPT [0:0]', '-A POSTROUTING --out-interface eth0 --jump MASQUERADE')
          expect(rules['ip6']).not_to include('*nat')
        end
      end

      context 'with raw statements behind structured matches' do
        let(:title) { 'keepalived and vrrp' }
        let(:params) do
          {
            interface: ['eth1', 'br-+'],
            rules: ['proto vrrp ACCEPT', "daddr 224.0.0.18 {\n    proto 112 ACCEPT;\n}"],
            order: '02',
          }
        end

        it do
          expect(rendered_content('/etc/ferm/rules.d/02-keepalived_and_vrrp.conf')).to eq(<<~FERM)
            # Managed by Puppet: Ferm::Rule[keepalived and vrrp]
            domain (ip ip6) table filter chain INPUT {
                interface (eth1 br-+) {
                    proto vrrp ACCEPT;
                    daddr 224.0.0.18 {
                        proto 112 ACCEPT;
                    }
                }
            }
          FERM
        end

        it 'is accepted by ferm', :ferm do
          rules = expect_valid_for_ferm
          expect(rules['ip']).to include('-A INPUT --in-interface eth1 --protocol vrrp --jump ACCEPT', '-A INPUT --in-interface br-+ --destination 224.0.0.18 --protocol 112 --jump ACCEPT')
          expect(rules['ip6']).to include('-A INPUT --in-interface eth1 --protocol vrrp --jump ACCEPT')
        end
      end

      context 'with a port forwarding' do
        let(:params) do
          {
            domain: ['ip'],
            table: 'nat',
            chain: 'PREROUTING',
            interface: 'eth0',
            proto: 'tcp',
            dport: '8080',
            rules: 'DNAT to 192.0.2.10:80',
          }
        end

        it 'is accepted by ferm', :ferm do
          expect(expect_valid_for_ferm['ip']).to include('-A PREROUTING --in-interface eth0 --protocol tcp --dport 8080 --jump DNAT --to-destination 192.0.2.10:80')
        end
      end

      context 'with a jump from several chains' do
        let(:pre_condition) { "include ferm\nferm::chain { 'WEB': }" }
        let(:params) do
          {
            chain: %w[INPUT FORWARD],
            daddr: '$WEB_SERVERS',
            outerface: 'wg0',
            proto: %w[tcp udp],
            sport: '1024:',
            dport: 'https',
            action: 'WEB',
          }
        end

        it { expect(rendered_content('/etc/ferm/rules.d/50-web.conf')).to match(%r{^domain \(ip ip6\) table filter chain \(INPUT FORWARD\) \{\n    daddr \$WEB_SERVERS outerface wg0 proto \(tcp udp\) sport 1024: dport https jump WEB;\n\}$}) }
      end

      context 'when absent, without action nor rules' do
        let(:params) { { ensure: 'absent' } }

        it { is_expected.to compile.with_all_deps }

        it { is_expected.to contain_file('/etc/ferm/puppet-preflight/rules.d/50-web.conf').with_ensure('absent') }
        it { is_expected.to contain_file('/etc/ferm/rules.d/50-web.conf').with_ensure('absent') }
      end

      context 'with a raw statement ferm rejects' do
        let(:params) { { rules: 'proto tcp dport 22 ACCEPT }' } }

        it('fails the check', :ferm) { expect(expect_valid_for_ferm(valid: false)).to match(%r{Error in /.*/rules\.d/50-web\.conf}) }
      end

      context 'with both an action and rules' do
        let(:params) { { action: 'ACCEPT', rules: 'ACCEPT' } }

        it { is_expected.to compile.and_raise_error(%r{exactly one of action and rules}) }
      end

      context 'without action nor rules' do
        let(:params) { { proto: 'tcp' } }

        it { is_expected.to compile.and_raise_error(%r{exactly one of action and rules}) }
      end

      context 'with a port without protocol' do
        let(:params) { { dport: 22, action: 'ACCEPT' } }

        it { is_expected.to compile.and_raise_error(%r{sport and dport need proto}) }
      end

      context 'with an empty list of sources' do
        let(:params) { { saddr: [], action: 'ACCEPT' } }

        it { is_expected.to compile.and_raise_error(%r{saddr}) }
      end

      context 'with a domain written as a string of both' do
        let(:params) { { domain: 'ip ip6', action: 'ACCEPT' } }

        it { is_expected.to compile.and_raise_error(%r{domain}) }
      end

      context 'with a target that takes options as action' do
        let(:params) { { action: 'DNAT to 192.0.2.1' } }

        it { is_expected.to compile.and_raise_error(%r{action}) }
      end
    end
  end
end
