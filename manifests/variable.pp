# @summary A ferm variable, for the rules and snippets
#
# Writes `@def $<variable> = <value>;` to `definitions.d`, read before the
# rules. A list makes ferm repeat a rule for each of its values; with an
# empty list, ferm writes no rule.
#
# @example
#   ferm::variable { 'TRUSTED':
#     value => ['192.0.2.0/24', '2001:db8::/64'],
#   }
#   ferm::rule { 'nrpe':
#     saddr  => '$TRUSTED',
#     proto  => 'tcp',
#     dport  => 5666,
#     action => 'ACCEPT',
#   }
#
# @param value
#   Value, or list of values.
# @param ensure
#   Whether the variable exists.
# @param order
#   Position of the file in `definitions.d`, for the variables using
#   others.
# @param variable
#   Name of the variable, without `$`.
# @param description
#   Comment written in the file.
define ferm::variable (
  Variant[Ferm::Value, Array[Ferm::Value]] $value,
  Enum['present', 'absent'] $ensure = 'present',
  Ferm::Order $order = '50',
  Ferm::VariableName $variable = $title,
  Optional[Ferm::Comment] $description = undef,
) {
  unless defined(Class['ferm']) {
    fail('You must include the ferm base class before using any ferm defined resources')
  }

  $rendered = $value ? {
    Array[Any, 0, 0] => '()',
    default          => ferm::list($value),
  }

  ferm::file { "definitions.d/${ferm::filename($order, $title)}":
    ensure  => $ensure,
    content => epp('ferm/fragment.epp', {
      'resource'    => "Ferm::Variable[${title}]",
      'description' => $description,
      'body'        => "@def \$${variable} = ${rendered};",
    }),
  }
}
