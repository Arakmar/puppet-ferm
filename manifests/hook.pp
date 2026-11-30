# @summary A shell command ferm runs around the loading of the rules
#
# Writes `@hook <type> '<command>';` to `definitions.d`. ferm runs `pre`
# hooks before loading the rules, `post` hooks after, and `flush` hooks
# after flushing them when the service stops. The check of Puppet runs
# none, the loading of the rules runs them.
#
# @example Load the sets of ipset before the rules using them
#   ferm::hook { 'ipset':
#     type    => 'pre',
#     command => 'ipset restore -exist -file /etc/ipset.conf',
#   }
#
# @param type
#   When ferm runs the command.
# @param command
#   Shell command, on a single line and without single quote.
# @param ensure
#   Whether the hook exists.
# @param order
#   Position of the file in `definitions.d`, which orders the hooks of a
#   type.
# @param description
#   Comment written in the file.
define ferm::hook (
  Enum['pre', 'post', 'flush'] $type,
  Ferm::Command $command,
  Enum['present', 'absent'] $ensure = 'present',
  Ferm::Order $order = '50',
  Optional[Ferm::Comment] $description = undef,
) {
  unless defined(Class['ferm']) {
    fail('You must include the ferm base class before using any ferm defined resources')
  }

  ferm::file { "definitions.d/${ferm::filename($order, $title)}":
    ensure  => $ensure,
    content => epp('ferm/fragment.epp', {
      'resource'    => "Ferm::Hook[${title}]",
      'description' => $description,
      'body'        => "@hook ${type} '${command}';",
    }),
  }
}
