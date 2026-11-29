# @summary The name of the file of a ferm resource in its directory
#
# The order on two digits, then the title, whose characters but letters,
# digits, `_`, `.` and `-` are replaced with `_`, and `.conf`: ferm skips
# the names ending with `~` or `.dpkg-old`.
#
# @param order The position of the file in its directory.
# @param title The title of the resource.
# @return [String] The name of the file.
#
# @example
#   ferm::filename('02', 'imap ssl')  # => '02-imap_ssl.conf'
function ferm::filename(Ferm::Order $order, String[1] $title) >> String {
  $number = $order ? {
    Integer => $order,
    default => Integer($order, 10),
  }

  sprintf('%02d-%s.conf', $number, $title.regsubst(/[^A-Za-z0-9_.-]/, '_', 'G'))
}
