# @summary The position of a file among the others of its directory
#
# ferm reads the files of a directory sorted by name, and their names start
# with this number on two digits.
#
# @example
#   5
#   '05'
type Ferm::Order = Variant[Integer[0, 99], Pattern[/\A\d{2}\z/]]
