# frozen_string_literal: true

# Reads the rules the kernel holds, with the tools ferm writes them with:
# like ferm, the legacy iptables tools when they are installed.
module FermAcceptance
  TABLES = %w[filter nat mangle raw].freeze

  # Rules of each kind. SSH stays open, Beaker reaches the host through it.
  BASE_MANIFEST = <<~PUPPET
    class { 'ferm': }

    ferm::variable { 'TRUSTED':
      value => ['192.0.2.0/24', '2001:db8::/64'],
    }

    ferm::chain { 'SERVICES': }

    ferm::rule { 'services':
      order  => '10',
      proto  => 'tcp',
      action => 'SERVICES',
    }

    ferm::snippet { 'flags':
      content => "domain ip table mangle chain PREROUTING proto tcp tcp-flags (SYN FIN) (SYN FIN) DROP;\\n",
    }

    ferm::rule { 'masquerade':
      domain    => 'ip',
      table     => 'nat',
      chain     => 'POSTROUTING',
      outerface => 'eth0',
      rules     => 'MASQUERADE',
    }

    ferm::hook { 'loaded':
      type    => 'post',
      command => 'touch /run/ferm-acceptance-hook',
    }
  PUPPET

  def self.https_rule(state: 'present')
    <<~PUPPET
      ferm::rule { 'https':
        ensure => '#{state}',
        chain  => 'SERVICES',
        saddr  => '$TRUSTED',
        proto  => 'tcp',
        dport  => 443,
        action => 'ACCEPT',
      }
    PUPPET
  end

  def self.broken_rule(statement)
    <<~PUPPET
      ferm::rule { 'broken':
        rules => '#{statement}',
      }
    PUPPET
  end

  # The rules of the tables of both domains the tests use.
  def self.all_rules
    %w[ip ip6].product(%w[filter nat mangle]).to_h { |domain, table| ["#{domain} #{table}", rules(domain, table)] }
  end

  def self.save_command(domain)
    @save_command ||= {}
    @save_command[domain] ||= begin
      tool = (domain == 'ip') ? 'iptables' : 'ip6tables'
      legacy = shell("command -v #{tool}-legacy-save", acceptable_exit_codes: [0, 1]).stdout.strip
      legacy.empty? ? "#{tool}-save" : legacy
    end
  end

  # The rules of a table, without the comments and the counters.
  def self.rules(domain, table = 'filter')
    shell("#{save_command(domain)} -t #{table}").stdout.lines(chomp: true)
                                                .grep_v(%r{\A#})
                                                .map { |line| line.sub(%r{ \[\d+:\d+\]\z}, '') }
  end

  # Prints the kernel, the tools and the tables the container can use, so
  # that the log of a failing run tells a broken module from a host
  # without the tables.
  def self.report
    logger.notify("Kernel #{shell('uname -r').stdout.strip}")
    %w[ip ip6].each do |domain|
      TABLES.each do |table|
        result = shell("#{save_command(domain)} -t #{table}", acceptable_exit_codes: (0..255))
        logger.notify("#{save_command(domain)} -t #{table}: exit #{result.exit_code}")
      end
    end
  end
end

RSpec.configure do |c|
  c.before(:suite) { FermAcceptance.report }
end
