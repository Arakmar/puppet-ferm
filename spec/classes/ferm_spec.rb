# frozen_string_literal: true

require 'spec_helper'

describe 'ferm' do
  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      debian = os_facts[:os]['family'] == 'Debian'

      let(:facts) { os_facts }
      # The group and mode the postinst of Debian sets
      let(:group) { (facts[:os]['family'] == 'Debian') ? 'adm' : 'root' }
      let(:config_dir_mode) { (facts[:os]['family'] == 'Debian') ? '2750' : '0750' }

      context 'with default parameters' do
        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_class('ferm::install').that_comes_before('Class[ferm::config]') }
        it { is_expected.to contain_class('ferm::config').that_comes_before('Class[ferm::service]') }
        it { is_expected.to contain_package('ferm').with_ensure('installed') }

        it do
          is_expected.to contain_service('ferm').with(
            ensure: 'running',
            enable: true,
            restart: '/usr/bin/systemctl reload ferm',
          )
        end

        it { is_expected.to contain_file('/etc/ferm').with(ensure: 'directory', owner: 'root', group: group, mode: config_dir_mode) }

        ['/etc/ferm/puppet-preflight', '/etc/ferm/puppet-preflight/definitions.d', '/etc/ferm/puppet-preflight/rules.d'].each do |dir|
          it do
            is_expected.to contain_file(dir)
              .with(ensure: 'directory', group: group, mode: '0750', recurse: true, purge: true, force: true)
              .that_comes_before('Exec[ferm-preflight]')
          end
        end

        %w[definitions.d rules.d].each do |dir|
          it 'installs a copy of the preflight directory once it is loaded' do
            is_expected.to contain_file("/etc/ferm/#{dir}")
              .with(ensure: 'directory', source: "/etc/ferm/puppet-preflight/#{dir}", group: group, mode: '0640', recurse: true, purge: true, force: true)
              .that_requires('Exec[ferm-preflight]')
              .that_comes_before('Class[ferm::service]')
          end
        end

        it do
          is_expected.to contain_file('/etc/ferm/puppet-preflight/ferm.conf')
            .with(ensure: 'file', owner: 'root', group: group, mode: '0640')
            .that_comes_before('Exec[ferm-preflight]')
        end

        it 'installs a copy of the preflight main file once it is loaded' do
          is_expected.to contain_file('/etc/ferm/ferm.conf')
            .with(ensure: 'file', source: '/etc/ferm/puppet-preflight/ferm.conf', owner: 'root', group: group, mode: '0640')
            .that_requires('Exec[ferm-preflight]')
            .that_comes_before('Class[ferm::service]')
        end

        it 'loads the preflight copy unless it is installed' do
          is_expected.to contain_exec('ferm-preflight').with(
            command: ['ferm', '/etc/ferm/puppet-preflight/ferm.conf'],
            path: ['/usr/sbin', '/usr/bin', '/sbin', '/bin'],
          )
          unless_command = catalogue.resource('Exec', 'ferm-preflight')[:unless]
          expect(unless_command.size).to eq(1)
          expect(unless_command.first).to include('/bin/sh', '-c', 'ferm-preflight', '/etc/ferm')
        end

        it 'writes the base rules between the includes' do
          expect(rendered_content('/etc/ferm/puppet-preflight/ferm.conf')).to eq(<<~FERM)
            # Managed by Puppet (ferm)
            @include 'definitions.d/';

            domain (ip ip6) table filter {
                chain INPUT {
                    policy DROP;
                    mod conntrack ctstate INVALID DROP;
                    mod conntrack ctstate (ESTABLISHED RELATED) ACCEPT;
                    interface lo ACCEPT;
                    proto icmp ACCEPT;
                    proto tcp dport 22 ACCEPT;
                }

                chain FORWARD {
                    policy DROP;
                    mod conntrack ctstate INVALID DROP;
                    mod conntrack ctstate (ESTABLISHED RELATED) ACCEPT;
                }

                chain OUTPUT {
                    policy ACCEPT;
                }
            }

            @include 'rules.d/';
          FERM
        end

        if debian
          it { is_expected.not_to contain_file('/etc/ferm.conf') }

          it do
            is_expected.to contain_file('/etc/default/ferm').with(owner: 'root', group: 'root', mode: '0644')
            expect(rendered_content('/etc/default/ferm')).to match(%r{^ENABLED="yes"$}).and match(%r{^CACHE="no"$}).and match(%r{^FAST="yes"$})
          end
        else
          it { is_expected.not_to contain_file('/etc/default/ferm') }

          it do
            is_expected.to contain_file('/etc/ferm.conf')
              .with(ensure: 'file', group: 'root', mode: '0640', content: "# Managed by Puppet (ferm)\n@include '/etc/ferm/ferm.conf';\n")
              .that_requires('Exec[ferm-preflight]')
          end
        end

        it 'is accepted by ferm', :ferm do
          rules = expect_valid_for_ferm
          %w[ip ip6].each do |domain|
            expect(rules[domain]).to include(':INPUT DROP [0:0]', ':FORWARD DROP [0:0]', ':OUTPUT ACCEPT [0:0]', '-A INPUT --in-interface lo --jump ACCEPT', '-A INPUT --protocol tcp --dport 22 --jump ACCEPT')
          end
          expect(rules['ip']).to include('-A INPUT --protocol icmp --jump ACCEPT')
          expect(rules['ip6']).to include('-A INPUT --protocol icmpv6 --jump ACCEPT')
        end
      end

      context 'with the service stopped' do
        let(:params) { { service_ensure: 'stopped', service_enable: false } }

        it { is_expected.to contain_service('ferm').with(ensure: 'stopped', enable: false) }
        it { is_expected.to contain_exec('ferm-preflight').with_command(['ferm', '--remote', '/etc/ferm/puppet-preflight/ferm.conf']) }
      end

      context 'without managing the package and the service' do
        let(:params) { { manage_package: false, manage_service: false } }

        it { is_expected.to compile.with_all_deps }
        it { is_expected.not_to contain_package('ferm') }
        it { is_expected.not_to contain_service('ferm') }
        it { is_expected.to contain_exec('ferm-preflight').with_command(['ferm', '--remote', '/etc/ferm/puppet-preflight/ferm.conf']) }
      end

      context 'with another package and service' do
        let(:params) { { package_name: 'ferm-git', package_ensure: 'latest', service_name: 'firewall' } }

        it { is_expected.to contain_package('ferm-git').with_ensure('latest') }
        it { is_expected.to contain_service('firewall').with_restart('/usr/bin/systemctl reload firewall') }
      end

      context 'with another configuration directory' do
        let(:params) { { config_dir: '/srv/ferm', service_config_file: '/etc/ferm.conf', manage_default_file: false } }

        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_file('/srv/ferm/puppet-preflight/rules.d') }
        it { is_expected.to contain_file('/srv/ferm/ferm.conf').with_source('/srv/ferm/puppet-preflight/ferm.conf') }
        it { is_expected.to contain_file('/etc/ferm.conf').with_content(%r{^@include '/srv/ferm/ferm.conf';$}) }
        it { is_expected.not_to contain_file('/etc/default/ferm') }
        it { is_expected.to contain_exec('ferm-preflight').with_command(['ferm', '/srv/ferm/puppet-preflight/ferm.conf']) }
      end

      context 'with stricter base rules' do
        let(:params) do
          {
            domains: ['ip'],
            input_policy: 'DROP',
            forward_policy: 'ACCEPT',
            output_policy: 'DROP',
            drop_invalid: false,
            allow_icmp: false,
            ssh_port: 2222,
          }
        end

        it 'writes them' do
          expect(rendered_content('/etc/ferm/puppet-preflight/ferm.conf')).to eq(<<~FERM)
            # Managed by Puppet (ferm)
            @include 'definitions.d/';

            domain ip table filter {
                chain INPUT {
                    policy DROP;
                    mod conntrack ctstate (ESTABLISHED RELATED) ACCEPT;
                    interface lo ACCEPT;
                    proto tcp dport 2222 ACCEPT;
                }

                chain FORWARD {
                    policy ACCEPT;
                    mod conntrack ctstate (ESTABLISHED RELATED) ACCEPT;
                }

                chain OUTPUT {
                    policy DROP;
                    mod conntrack ctstate (ESTABLISHED RELATED) ACCEPT;
                    outerface lo ACCEPT;
                }
            }

            @include 'rules.d/';
          FERM
        end

        it 'is accepted by ferm', :ferm do
          rules = expect_valid_for_ferm
          expect(rules['ip']).to include(':OUTPUT DROP [0:0]', '-A OUTPUT --out-interface lo --jump ACCEPT', '-A INPUT --protocol tcp --dport 2222 --jump ACCEPT')
          expect(rules['ip6']).to be_empty
        end
      end

      context 'without ICMP' do
        let(:params) { { allow_icmp: false } }

        it { expect(rendered_content('/etc/ferm/puppet-preflight/ferm.conf')).not_to include('proto icmp') }

        it 'still accepts the neighbour discovery of IPv6', :ferm do
          rules = expect_valid_for_ferm
          expect(rules['ip'].grep(%r{icmp})).to be_empty
          expect(rules['ip6']).to include(
            '-A INPUT --protocol ipv6-icmp --icmpv6-type neighbour-solicitation --jump ACCEPT',
            '-A INPUT --protocol ipv6-icmp --icmpv6-type router-advertisement --jump ACCEPT',
          )
        end

        context 'nor neighbour discovery' do
          let(:params) { { allow_icmp: false, allow_ipv6_ndp: false } }

          it { expect(rendered_content('/etc/ferm/puppet-preflight/ferm.conf')).not_to include('icmp') }
        end

        context 'in IPv4 only' do
          let(:params) { { allow_icmp: false, domains: ['ip'] } }

          it { expect(rendered_content('/etc/ferm/puppet-preflight/ferm.conf')).not_to include('icmp') }
        end
      end

      context 'without the base rules' do
        let(:params) { { manage_base_rules: false } }

        it { expect(rendered_content('/etc/ferm/puppet-preflight/ferm.conf')).to eq("# Managed by Puppet (ferm)\n@include 'definitions.d/';\n\n@include 'rules.d/';\n") }
        it('is accepted by ferm', :ferm) { expect_valid_for_ferm }
      end

      context 'with resources from Hiera' do
        let(:params) do
          {
            rules: { 'https' => { 'proto' => 'tcp', 'dport' => 443, 'saddr' => '$LAN', 'action' => 'ACCEPT' } },
            snippets: { 'docker' => { 'order' => '00', 'content' => "domain ip table filter chain DOCKER @preserve;\n" } },
            chains: { 'DOCKER-USER' => {} },
            variables: { 'LAN' => { 'value' => ['192.0.2.0/24', '2001:db8::/64'] } },
            hooks: { 'flag' => { 'type' => 'post', 'command' => 'touch /run/ferm-loaded' } },
          }
        end

        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_ferm__rule('https').with(proto: 'tcp', dport: 443, action: 'ACCEPT') }
        it { is_expected.to contain_ferm__snippet('docker').with_order('00') }
        it { is_expected.to contain_ferm__chain('DOCKER-USER') }
        it { is_expected.to contain_ferm__variable('LAN') }
        it { is_expected.to contain_ferm__hook('flag').with_type('post') }

        it 'is accepted by ferm', :ferm do
          rules = expect_valid_for_ferm
          expect(rules['ip']).to include(':DOCKER - [0:0]', ':DOCKER-USER - [0:0]', '-A INPUT --source 192.0.2.0/24 --protocol tcp --dport 443 --jump ACCEPT')
          expect(rules['ip6']).to include(':DOCKER-USER - [0:0]', '-A INPUT --source 2001:db8::/64 --protocol tcp --dport 443 --jump ACCEPT')
          expect(rules['ip6']).not_to include(':DOCKER - [0:0]')
        end
      end

      context 'with rules in classes ordered between them' do
        let(:pre_condition) do
          <<~PUPPET
            class web {
              ferm::rule { 'https': proto => 'tcp', dport => 443, action => 'ACCEPT' }
            }
            class agent {
              require web
              ferm::rule { 'agent': proto => 'tcp', dport => 1514, action => 'ACCEPT' }
            }
            include agent
          PUPPET
        end

        it { is_expected.to compile.with_all_deps }
      end

      context 'with an invalid policy' do
        let(:params) { { input_policy: 'REJECT' } }

        it { is_expected.to compile.and_raise_error(%r{input_policy}) }
      end
    end
  end
end
