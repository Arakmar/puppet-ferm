# @summary A shell command run by a ferm hook, on a single line
#
# It is written between single quotes, which it cannot contain.
type Ferm::Command = Pattern[/\A[^'\r\n]*\S[^'\r\n]*\z/]
