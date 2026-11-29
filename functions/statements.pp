# @summary Normalises raw ferm statements
#
# Strips each statement and ends it with `;` unless it ends with `;` or a
# block (`}`): ferm rejects an empty statement such as `};`.
#
# @api private
#
# @param statements One statement or several.
# @return [Array[String]] The statements.
function ferm::statements(Variant[Ferm::Statement, Array[Ferm::Statement]] $statements) >> Array[String] {
  [$statements].flatten.map |$statement| {
    $stripped = $statement.strip
    $stripped ? {
      /[;}]\z/ => $stripped,
      default  => "${stripped};",
    }
  }
}
