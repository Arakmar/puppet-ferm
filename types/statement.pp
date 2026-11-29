# @summary A statement of the ferm language
#
# One or several lines. `;` is appended unless it ends with `;` or `}`.
#
# @example
#   'proto tcp dport 22 ACCEPT'
#   'outerface eth0 MASQUERADE'
type Ferm::Statement = Pattern[/\S/]
