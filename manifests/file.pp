# @summary A file of the ferm configuration, checked and loaded first
#
# Writes the file to the preflight copy of the configuration, before
# Exec[ferm-preflight] checks and loads that copy. ferm::config installs the
# copy afterwards: the files of the defined types are all before the exec,
# whatever the order of the classes declaring them.
#
# @api private
#
# @param ensure
#   Whether the file exists.
# @param content
#   Content of the file.
# @param source
#   Source of the file.
define ferm::file (
  Enum['present', 'absent'] $ensure = 'present',
  Optional[String] $content = undef,
  Optional[Stdlib::Filesource] $source = undef,
) {
  assert_private()

  $file_ensure = $ensure ? {
    'present' => 'file',
    default   => 'absent',
  }

  file { "${ferm::config_dir}/puppet-preflight/${title}":
    ensure  => $file_ensure,
    owner   => 'root',
    group   => $ferm::config_group,
    mode    => '0640',
    content => $content,
    source  => $source,
    before  => Exec['ferm-preflight'],
  }
}
