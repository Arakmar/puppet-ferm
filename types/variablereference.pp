# @summary A reference to a ferm variable, see ferm::variable
#
# @example
#   '$TRUSTED'
type Ferm::VariableReference = Pattern[/\A\$[A-Za-z_][A-Za-z0-9_]*\z/]
