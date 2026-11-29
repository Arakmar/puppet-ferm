# @summary A port: a number, a range or a service name (see /etc/services)
#
# A number, also as a string, a range `first:last`, either bound left out
# when open, or a service name.
#
# @example
#   22
#   '6800:7300'
#   'https'
type Ferm::Port = Variant[
  Stdlib::Port,
  Pattern[/\A(\d{1,5}(:\d{0,5})?|:\d{1,5})\z/],
  Pattern[/\A[a-z][a-z0-9-]*\z/],
]
