# @summary The name of a ferm variable, without its `$`
type Ferm::VariableName = Pattern[/\A[A-Za-z_][A-Za-z0-9_]*\z/]
