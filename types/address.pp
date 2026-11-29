# @summary A source or destination address
#
# An IPv4 or IPv6 address or network, a host name resolved when the rules
# are loaded, or a ferm variable. In a rule of both domains, ferm keeps
# the addresses of each family in its own domain.
#
# @example
#   '192.0.2.0/24'
#   '2001:db8::1'
#   'backup.example.org'
#   '$TRUSTED'
type Ferm::Address = Variant[Stdlib::IP::Address, Stdlib::Fqdn, Ferm::VariableReference]
