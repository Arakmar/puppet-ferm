# @summary Indents each non-empty line of a text by four spaces
#
# @api private
#
# @param text The text to indent.
# @return [String] The indented text.
function ferm::indent(String $text) >> String {
  $text.split("\n").map |$line| {
    $line ? {
      ''      => '',
      default => "    ${line}",
    }
  }.join("\n")
}
