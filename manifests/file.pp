# @summary A file of the ferm configuration, checked and loaded first
#
# Writes the file to the preflight copy of the configuration, then, once
# Exec[ferm-preflight] has checked and loaded that copy, to the
# configuration itself.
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

  $attributes = {
    'ensure'  => $ensure ? {
      'present' => 'file',
      default   => 'absent',
    },
    'owner'   => 'root',
    'group'   => $ferm::config_group,
    'mode'    => '0640',
    'content' => $content,
    'source'  => $source,
  }

  file { "${ferm::config_dir}/puppet-preflight/${title}":
    *      => $attributes,
    before => Exec['ferm-preflight'],
  }

  file { "${ferm::config_dir}/${title}":
    *       => $attributes,
    require => Exec['ferm-preflight'],
    before  => Class['ferm::service'],
  }
}
