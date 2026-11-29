# @summary A file of raw ferm configuration
#
# Writes the file as given to `rules.d`, read after the base rules, or to
# `definitions.d`, read before them, as `<order>-<title>.conf`. Its relative
# `@include` lines are resolved from that directory, and the snippet is
# checked and loaded like the generated files.
#
# @example Chains other tools fill, kept as they are by ferm
#   ferm::snippet { 'docker':
#     order   => '00',
#     content => "domain (ip ip6) table filter chain (DOCKER DOCKER-ISOLATION-STAGE-1) @preserve;\n",
#   }
#
# @example A function for the other files
#   ferm::snippet { 'functions':
#     section => 'definitions',
#     source  => 'puppet:///modules/profile/ferm/functions.conf',
#   }
#
# @param ensure
#   Whether the snippet exists.
# @param order
#   Position of the file in its directory.
# @param section
#   Directory of the file: `rules` for `rules.d`, `definitions` for
#   `definitions.d`.
# @param content
#   Content of the file. Exclusive with `source`.
# @param source
#   Source of the file. Exclusive with `content`.
define ferm::snippet (
  Enum['present', 'absent'] $ensure = 'present',
  Ferm::Order $order = '50',
  Enum['definitions', 'rules'] $section = 'rules',
  Optional[String[1]] $content = undef,
  Optional[Stdlib::Filesource] $source = undef,
) {
  unless defined(Class['ferm']) {
    fail('You must include the ferm base class before using any ferm defined resources')
  }

  if $ensure == 'present' and ($content =~ Undef) == ($source =~ Undef) {
    fail("Ferm::Snippet[${title}]: exactly one of content and source must be set")
  }

  ferm::file { "${section}.d/${ferm::filename($order, $title)}":
    ensure  => $ensure,
    content => $content,
    source  => $source,
  }
}
