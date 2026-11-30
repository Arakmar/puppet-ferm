# @summary A chain name, built-in or user-defined
#
# iptables accepts at most 28 characters.
#
# @example
#   'INPUT'
#   'DOCKER-USER'
type Ferm::ChainName = Pattern[/\A[A-Za-z0-9_][A-Za-z0-9_.-]{0,27}\z/]
