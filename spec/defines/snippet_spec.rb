# frozen_string_literal: true

require 'spec_helper'

describe 'ferm::snippet' do
  let(:title) { 'block-attacks' }

  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }
      let(:pre_condition) { 'include ferm' }

      context 'without the ferm class' do
        let(:pre_condition) { '' }
        let(:params) { { content: "chain INPUT;\n" } }

        it { is_expected.to compile.and_raise_error(%r{must include the ferm base class}) }
      end

      context 'with a content' do
        let(:params) do
          {
            order: '10',
            content: <<~FERM,
              table mangle chain PREROUTING proto tcp {
                  tcp-flags (FIN SYN RST PSH ACK URG) NONE DROP;
                  tcp-flags (SYN FIN) (SYN FIN) DROP;
              }
            FERM
          }
        end

        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_file('/etc/ferm/puppet-preflight/rules.d/10-block-attacks.conf').with_content(params[:content]).that_comes_before('Exec[ferm-preflight]') }
        it { is_expected.to contain_file('/etc/ferm/rules.d/10-block-attacks.conf').with_content(params[:content]).that_requires('Exec[ferm-preflight]') }

        it 'is accepted by ferm', :ferm do
          rules = expect_valid_for_ferm
          expect(rules['ip']).to include('*mangle', '-A PREROUTING --protocol tcp --tcp-flags FIN,SYN,RST,PSH,ACK,URG NONE --jump DROP')
          expect(rules['ip6']).not_to include('*mangle')
        end
      end

      context 'with a source, among the definitions' do
        let(:params) { { section: 'definitions', source: 'puppet:///modules/profile/ferm/functions.conf' } }

        it { is_expected.to contain_file('/etc/ferm/puppet-preflight/definitions.d/50-block-attacks.conf').with(source: 'puppet:///modules/profile/ferm/functions.conf', content: nil) }
        it { is_expected.to contain_file('/etc/ferm/definitions.d/50-block-attacks.conf').with_source('puppet:///modules/profile/ferm/functions.conf') }
      end

      context 'with a function used by a rule' do
        let(:title) { 'functions' }
        let(:pre_condition) do
          <<~PUPPET
            include ferm
            ferm::rule { 'dns':
              rules => '&SERVICE(udp, 53)',
            }
          PUPPET
        end
        let(:params) { { section: 'definitions', content: "@def &SERVICE($proto, $port) = {\n    proto $proto dport $port ACCEPT;\n}\n" } }

        it('is accepted by ferm', :ferm) { expect(expect_valid_for_ferm['ip']).to include('-A INPUT --protocol udp --dport 53 --jump ACCEPT') }
      end

      context 'when absent' do
        let(:params) { { ensure: 'absent' } }

        it { is_expected.to contain_file('/etc/ferm/rules.d/50-block-attacks.conf').with_ensure('absent') }
      end

      context 'with both a content and a source' do
        let(:params) { { content: "chain INPUT;\n", source: 'puppet:///modules/profile/ferm/base.conf' } }

        it { is_expected.to compile.and_raise_error(%r{exactly one of content and source}) }
      end

      context 'without content nor source' do
        it { is_expected.to compile.and_raise_error(%r{exactly one of content and source}) }
      end
    end
  end
end
