# @summary A chain: created, given a policy, or preserved
#
# Writes `rules.d/<order>-<title>.conf`, by default before the rules
# (`00`). Without `policy` nor `preserve`, it creates a user-defined chain,
# which ferm::rule can then fill or jump to.
#
# With `preserve`, ferm keeps the rules other tools (Docker, libvirt,
# fail2ban...) put in the chain when it loads its own: no ferm::rule may
# use it. ferm reads them back from the backend it writes to (see the
# Limitations of the README).
#
# @example A chain filled by rules
#   ferm::chain { 'DOCKER-USER': }
#
# @example The policy of the nat POSTROUTING chain, in IPv4 only
#   ferm::chain { 'nat-postrouting':
#     domain => 'ip',
#     table  => 'nat',
#     chain  => 'POSTROUTING',
#     policy => 'ACCEPT',
#   }
#
# @example The chains of Docker
#   ferm::chain { 'docker':
#     chain    => ['DOCKER', 'DOCKER-ISOLATION-STAGE-1', 'DOCKER-ISOLATION-STAGE-2'],
#     preserve => true,
#   }
#
# @param ensure
#   Whether the file exists.
# @param order
#   Position of the file in `rules.d`.
# @param domain
#   Domains of the chain, the `domains` of the ferm class when undef.
# @param table
#   Table of the chain.
# @param chain
#   Name, or names, of the chain.
# @param policy
#   Policy, of a built-in chain only. Exclusive with `preserve`.
# @param preserve
#   Whether ferm keeps the rules of the chain. Exclusive with `policy`.
# @param description
#   Comment written in the file.
define ferm::chain (
  Enum['present', 'absent'] $ensure = 'present',
  Ferm::Order $order = '00',
  Optional[Variant[Ferm::Domain, Array[Ferm::Domain, 1]]] $domain = undef,
  Ferm::Table $table = 'filter',
  Variant[Ferm::ChainName, Array[Ferm::ChainName, 1]] $chain = $title,
  Optional[Ferm::Policy] $policy = undef,
  Boolean $preserve = false,
  Optional[Ferm::Comment] $description = undef,
) {
  unless defined(Class['ferm']) {
    fail('You must include the ferm base class before using any ferm defined resources')
  }

  $builtin = {
    'filter'   => ['INPUT', 'FORWARD', 'OUTPUT'],
    'nat'      => ['PREROUTING', 'INPUT', 'OUTPUT', 'POSTROUTING'],
    'mangle'   => ['PREROUTING', 'INPUT', 'FORWARD', 'OUTPUT', 'POSTROUTING'],
    'raw'      => ['PREROUTING', 'OUTPUT'],
    'security' => ['INPUT', 'FORWARD', 'OUTPUT'],
  }

  if $policy {
    if $preserve {
      fail("Ferm::Chain[${title}]: policy and preserve are exclusive")
    }

    $user_chains = [$chain].flatten - $builtin[$table]
    unless $user_chains.empty {
      fail("Ferm::Chain[${title}]: only the built-in chains of the ${table} table have a policy, not ${user_chains.join(', ')}")
    }
  }

  $statement = $preserve ? {
    true    => ' @preserve',
    default => $policy ? {
      undef   => '',
      default => " policy ${policy}",
    },
  }

  $domains = $domain ? {
    undef   => $ferm::domains,
    default => $domain,
  }

  ferm::file { "rules.d/${ferm::filename($order, $title)}":
    ensure  => $ensure,
    content => epp('ferm/fragment.epp', {
      'resource'    => "Ferm::Chain[${title}]",
      'description' => $description,
      'body'        => "domain ${ferm::list($domains)} table ${table} chain ${ferm::list($chain)}${statement};",
    }),
  }
}
