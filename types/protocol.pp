# @summary A protocol, by name (see /etc/protocols) or by number
#
# @example
#   'tcp'
#   'vrrp'
#   112
type Ferm::Protocol = Variant[Integer[0, 255], Pattern[/\A[a-z][a-z0-9-]*\z/]]
