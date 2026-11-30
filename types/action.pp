# @summary The verdict of a structured rule
#
# A target that needs no option, or a chain the packets jump to.
#
# @example
#   'ACCEPT'
#   'DOCKER-USER'
type Ferm::Action = Variant[
  Enum['ACCEPT', 'DROP', 'REJECT', 'RETURN', 'NOTRACK', 'MASQUERADE', 'LOG'],
  Ferm::ChainName,
]
