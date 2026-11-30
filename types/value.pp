# @summary A value of a ferm variable
#
# A number or a word: an address, a port, an interface, another variable.
#
# @example
#   '192.0.2.0/24'
#   443
#   '$LAN'
type Ferm::Value = Variant[Integer, Pattern[/\A[^\s;'"(){}#]+\z/]]
