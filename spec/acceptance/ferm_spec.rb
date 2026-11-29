# frozen_string_literal: true

require 'spec_helper_acceptance'

# The examples of a group run before its nested groups, among which the
# shared examples applying the manifests: the checks are nested groups too.
describe 'ferm' do
  def rules(domain = 'ip', table = 'filter')
    FermAcceptance.rules(domain, table)
  end

  context 'with rules of each kind' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) { FermAcceptance::BASE_MANIFEST + FermAcceptance.https_rule }
    end

    describe command('systemctl is-enabled ferm') do
      its(:stdout) { is_expected.to eq "enabled\n" }
    end

    describe command('systemctl is-active ferm') do
      its(:stdout) { is_expected.to eq "active\n" }
    end

    describe 'the loaded rules' do
      it 'hold the base rules in both domains' do
        %w[ip ip6].each do |domain|
          expect(rules(domain)).to include(
            ':INPUT DROP',
            ':FORWARD DROP',
            ':OUTPUT ACCEPT',
            '-A INPUT -m conntrack --ctstate INVALID -j DROP',
            '-A INPUT -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT',
            '-A INPUT -i lo -j ACCEPT',
            '-A INPUT -p tcp -m tcp --dport 22 -j ACCEPT',
          )
        end
        expect(rules('ip')).to include('-A INPUT -p icmp -j ACCEPT')
        expect(rules('ip6')).to include('-A INPUT -p ipv6-icmp -j ACCEPT')
      end

      it 'hold the chain and the rules, each address in its domain' do
        expect(rules('ip')).to include(':SERVICES -', '-A INPUT -p tcp -j SERVICES', '-A SERVICES -s 192.0.2.0/24 -p tcp -m tcp --dport 443 -j ACCEPT')
        expect(rules('ip6')).to include(':SERVICES -', '-A INPUT -p tcp -j SERVICES', '-A SERVICES -s 2001:db8::/64 -p tcp -m tcp --dport 443 -j ACCEPT')
      end

      it 'hold the other tables in the domains the rules name' do
        expect(rules('ip', 'nat')).to include('-A POSTROUTING -o eth0 -j MASQUERADE')
        expect(rules('ip', 'mangle')).to include('-A PREROUTING -p tcp -m tcp --tcp-flags FIN,SYN FIN,SYN -j DROP')
        expect(rules('ip6', 'nat').grep(%r{MASQUERADE})).to be_empty
      end

      it 'are loaded again from the installed files when the service restarts' do
        loaded = FermAcceptance.all_rules
        shell('systemctl restart ferm')
        expect(FermAcceptance.all_rules).to eq(loaded)
      end
    end

    describe file('/run/ferm-acceptance-hook') do
      it { is_expected.to be_file }
    end

    describe file('/etc/ferm/rules.d/50-https.conf') do
      it { is_expected.to be_file }
      its(:content) { is_expected.to match(%r{^    saddr \$TRUSTED proto tcp dport 443 ACCEPT;$}) }
    end
  end

  {
    'the kernel' => 'proto tcp dport 99999 ACCEPT',
    'ferm' => 'proto tcp dport ( ACCEPT',
  }.each do |rejecter, statement|
    context "with a rule #{rejecter} rejects" do
      it 'fails the runs, keeps the loaded rules and does not install it' do
        loaded = FermAcceptance.all_rules

        2.times do
          result = apply_manifest(FermAcceptance::BASE_MANIFEST + FermAcceptance.https_rule + FermAcceptance.broken_rule(statement), expect_failures: true)
          expect(result.stderr).to include('Exec[ferm-preflight]')
          expect(FermAcceptance.all_rules).to eq(loaded)
          expect(file('/etc/ferm/puppet-preflight/rules.d/50-broken.conf')).to be_file
          expect(file('/etc/ferm/rules.d/50-broken.conf')).not_to exist
        end
      end
    end
  end

  context 'once the broken rule is removed' do
    it_behaves_like 'an idempotent resource' do
      let(:manifest) { FermAcceptance::BASE_MANIFEST + FermAcceptance.https_rule }
    end

    describe file('/etc/ferm/puppet-preflight/rules.d/50-broken.conf') do
      it { is_expected.not_to exist }
    end
  end

  context 'with a rule absent and a file added by hand' do
    before(:context) do
      shell("echo 'domain ip table filter chain INPUT proto tcp dport 9999 ACCEPT;' > /etc/ferm/rules.d/99-manual.conf")
    end

    it_behaves_like 'an idempotent resource' do
      let(:manifest) { FermAcceptance::BASE_MANIFEST + FermAcceptance.https_rule(state: 'absent') }
    end

    describe 'the configuration' do
      it 'has neither file and the rule is unloaded' do
        expect(file('/etc/ferm/rules.d/50-https.conf')).not_to exist
        expect(file('/etc/ferm/rules.d/99-manual.conf')).not_to exist
        expect(rules('ip').grep(%r{--dport (443|9999)})).to be_empty
        expect(rules('ip6').grep(%r{--dport 443})).to be_empty
      end
    end
  end

  context 'with a chain another tool fills' do
    before(:context) do
      tool = FermAcceptance.save_command('ip').delete_suffix('-save')
      shell("#{tool} -N FOREIGN && #{tool} -A FOREIGN -j RETURN")
    end

    context 'when preserved' do
      it_behaves_like 'an idempotent resource' do
        let(:manifest) do
          <<~PUPPET
            #{FermAcceptance::BASE_MANIFEST}
            ferm::chain { 'FOREIGN':
              domain   => 'ip',
              preserve => true,
            }
          PUPPET
        end
      end

      describe 'the chain' do
        it('keeps its rules') { expect(rules('ip')).to include(':FOREIGN -', '-A FOREIGN -j RETURN') }
      end
    end

    context 'once no longer preserved' do
      it_behaves_like 'an idempotent resource' do
        let(:manifest) { FermAcceptance::BASE_MANIFEST }
      end

      describe 'the chain' do
        it('is removed') { expect(rules('ip').grep(%r{FOREIGN})).to be_empty }
      end
    end
  end
end
