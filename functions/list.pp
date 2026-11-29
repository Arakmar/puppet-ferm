# @summary Renders a value or a list of values in the ferm syntax
#
# A list of several values is written between parentheses, which makes
# ferm repeat the rule for each of them.
#
# @param value A value or a list of values.
# @return [String] The value, or the list.
#
# @example
#   ferm::list('eth0')            # => 'eth0'
#   ferm::list(['eth0'])          # => 'eth0'
#   ferm::list(['eth0', 'eth1'])  # => '(eth0 eth1)'
function ferm::list(Variant[Scalar, Array[Scalar]] $value) >> String {
  $value ? {
    Array[Any, 1, 1] => String($value[0]),
    Array            => "(${value.join(' ')})",
    default          => String($value),
  }
}
