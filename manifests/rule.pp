# @summary A firewall rule
#
# Writes `rules.d/<order>-<title>.conf`, read after the base rules and in the
# order of the file names. The rule matches the packets with the structured
# parameters, then either applies `action` or runs the raw ferm statements of
# `rules` on them: targets with options (DNAT, SNAT, LOG, MARK...),
# connection tracking or any other match are written there.
#
# Each list makes ferm repeat the rule for each of its values. In both
# domains, ferm keeps the addresses of each family in its own domain and
# leaves a rule out of a domain where none of its addresses remains.
#
# @example SSH from the LAN
#   ferm::rule { 'ssh':
#     saddr  => ['192.0.2.0/24', '2001:db8::/64'],
#     proto  => 'tcp',
#     dport  => 22,
#     action => 'ACCEPT',
#   }
#
# @example Raw statements behind structured matches
#   ferm::rule { 'keepalived':
#     interface => 'eth1',
#     rules     => ['proto vrrp daddr 224.0.0.18 ACCEPT'],
#   }
#
# @example A port forwarding
#   ferm::rule { 'dnat-web':
#     domain    => 'ip',
#     table     => 'nat',
#     chain     => 'PREROUTING',
#     interface => 'eth0',
#     proto     => 'tcp',
#     dport     => 8080,
#     rules     => 'DNAT to 192.0.2.10:80',
#   }
#
# @example Exported by the clients of a backup server, collected on it
#   @@ferm::rule { "backup-${facts['networking']['fqdn']}":
#     saddr  => $facts['networking']['ip'],
#     proto  => 'tcp',
#     dport  => 22,
#     action => 'ACCEPT',
#     tag    => 'backup.example.org',
#   }
#   # on backup.example.org
#   Ferm::Rule <<| tag == $trusted['certname'] |>>
#
# @param ensure
#   Whether the rule exists.
# @param order
#   Position of the file in `rules.d`.
# @param domain
#   Domains of the rule, the `domains` of the ferm class when undef.
# @param table
#   Table of the rule.
# @param chain
#   Chain, or chains, of the rule.
# @param saddr
#   Source addresses.
# @param daddr
#   Destination addresses.
# @param interface
#   Input interfaces.
# @param outerface
#   Output interfaces.
# @param proto
#   Protocols, needed by `sport` and `dport`.
# @param sport
#   Source ports.
# @param dport
#   Destination ports.
# @param action
#   Verdict of the matching packets: a target without option or a chain to
#   jump to. A present rule takes either `action` or `rules`.
# @param rules
#   Raw ferm statements run on the matching packets. A present rule takes
#   either `action` or `rules`.
# @param description
#   Comment written in the file.
define ferm::rule (
  Enum['present', 'absent'] $ensure = 'present',
  Ferm::Order $order = '50',
  Optional[Variant[Ferm::Domain, Array[Ferm::Domain, 1]]] $domain = undef,
  Ferm::Table $table = 'filter',
  Variant[Ferm::ChainName, Array[Ferm::ChainName, 1]] $chain = 'INPUT',
  Optional[Variant[Ferm::Address, Array[Ferm::Address, 1]]] $saddr = undef,
  Optional[Variant[Ferm::Address, Array[Ferm::Address, 1]]] $daddr = undef,
  Optional[Variant[Ferm::Interface, Array[Ferm::Interface, 1]]] $interface = undef,
  Optional[Variant[Ferm::Interface, Array[Ferm::Interface, 1]]] $outerface = undef,
  Optional[Variant[Ferm::Protocol, Array[Ferm::Protocol, 1]]] $proto = undef,
  Optional[Variant[Ferm::Port, Array[Ferm::Port, 1]]] $sport = undef,
  Optional[Variant[Ferm::Port, Array[Ferm::Port, 1]]] $dport = undef,
  Optional[Ferm::Action] $action = undef,
  Optional[Variant[Ferm::Statement, Array[Ferm::Statement, 1]]] $rules = undef,
  Optional[Ferm::Comment] $description = undef,
) {
  unless defined(Class['ferm']) {
    fail('You must include the ferm base class before using any ferm defined resources')
  }

  if $ensure == 'present' {
    if ($action =~ Undef) == ($rules =~ Undef) {
      fail("Ferm::Rule[${title}]: exactly one of action and rules must be set")
    }

    if ($sport =~ NotUndef or $dport =~ NotUndef) and $proto =~ Undef {
      fail("Ferm::Rule[${title}]: sport and dport need proto")
    }

    $matches = {
      'saddr'     => $saddr,
      'daddr'     => $daddr,
      'interface' => $interface,
      'outerface' => $outerface,
      'proto'     => $proto,
      'sport'     => $sport,
      'dport'     => $dport,
    }.filter |$keyword, $value| { $value =~ NotUndef }.map |$keyword, $value| { "${keyword} ${ferm::list($value)}" }

    if $action =~ NotUndef {
      $verdict = $action ? {
        Enum['ACCEPT', 'DROP', 'REJECT', 'RETURN', 'NOTRACK', 'MASQUERADE', 'LOG'] => $action,
        default                                                                    => "jump ${action}",
      }
      $statements = ["${($matches + [$verdict]).join(' ')};"]
    } elsif $matches.empty {
      $statements = ferm::statements($rules)
    } else {
      $statements = ["${matches.join(' ')} {"] + ferm::statements($rules).map |$statement| { ferm::indent($statement) } + ['}']
    }

    $domains = $domain ? {
      undef   => $ferm::domains,
      default => $domain,
    }

    $content = epp('ferm/fragment.epp', {
      'resource'    => "Ferm::Rule[${title}]",
      'description' => $description,
      'body'        => "domain ${ferm::list($domains)} table ${table} chain ${ferm::list($chain)} {\n${ferm::indent($statements.join("\n"))}\n}",
    })
  } else {
    $content = undef
  }

  ferm::file { "rules.d/${ferm::filename($order, $title)}":
    ensure  => $ensure,
    content => $content,
  }
}
