# @summary A network interface, `+` as a trailing wildcard, or a ferm variable
#
# @example
#   'eth0'
#   'br-+'
#   '$WAN'
type Ferm::Interface = Variant[Pattern[/\A[A-Za-z0-9_.:-]{1,15}\+?\z/], Ferm::VariableReference]
