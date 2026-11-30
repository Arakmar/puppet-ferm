# @summary Writes, checks and loads the ferm configuration
#
# Every file goes through ferm::file to the preflight copy, then
# Exec[ferm-preflight] checks it (`ferm --remote`, which reads no state of
# the host and runs no hook) and loads it, and only then is the copy
# installed, by recursive copies of its files. The exec runs as long as the
# two trees differ, so a failure is retried at each run. When the service is
# not managed or stopped, it only checks the copy.
#
# @api private
class ferm::config {
  assert_private()

  $preflight_dir = "${ferm::config_dir}/puppet-preflight"
  $load = $ferm::manage_service and $ferm::service_ensure == 'running'

  $directory = {
    'ensure'  => 'directory',
    'owner'   => 'root',
    'group'   => $ferm::config_group,
    'mode'    => '0750',
    'recurse' => true,
    'purge'   => true,
    'force'   => true,
  }

  file { $ferm::config_dir:
    ensure => 'directory',
    owner  => 'root',
    group  => $ferm::config_group,
    mode   => $ferm::config_dir_mode,
  }

  file { $preflight_dir:
    *      => $directory,
    before => Exec['ferm-preflight'],
  }

  ['definitions.d', 'rules.d'].each |$subdirectory| {
    file { "${preflight_dir}/${subdirectory}":
      *      => $directory,
      before => Exec['ferm-preflight'],
    }

    # The directories get the search permission of their read permission
    file { "${ferm::config_dir}/${subdirectory}":
      *       => $directory + { 'mode' => '0640', 'source' => "${preflight_dir}/${subdirectory}" },
      require => Exec['ferm-preflight'],
    }
  }

  file { "${ferm::config_dir}/ferm.conf":
    ensure  => 'file',
    owner   => 'root',
    group   => $ferm::config_group,
    mode    => '0640',
    source  => "${preflight_dir}/ferm.conf",
    require => Exec['ferm-preflight'],
  }

  ferm::file { 'ferm.conf':
    content => epp('ferm/ferm.conf.epp', {
      'manage_base_rules' => $ferm::manage_base_rules,
      'domains'           => $ferm::domains,
      'input_policy'      => $ferm::input_policy,
      'forward_policy'    => $ferm::forward_policy,
      'output_policy'     => $ferm::output_policy,
      'drop_invalid'      => $ferm::drop_invalid,
      'allow_established' => $ferm::allow_established,
      'allow_loopback'    => $ferm::allow_loopback,
      'allow_icmp'        => $ferm::allow_icmp,
      'allow_ipv6_ndp'    => $ferm::allow_ipv6_ndp,
      'allow_ssh'         => $ferm::allow_ssh,
      'ssh_port'          => $ferm::ssh_port,
    }),
  }

  # Compares the checksums of the files ferm reads in both copies
  $compare = @(SH)
    sums() { cd "$1" && find ferm.conf definitions.d rules.d -type f -exec sha256sum {} + | LC_ALL=C sort -k 2; }
    installed="$(sums "$1")" && candidate="$(sums "$1/puppet-preflight")" && [ "$installed" = "$candidate" ]
    | SH

  $command = $load ? {
    true    => ['ferm', "${preflight_dir}/ferm.conf"],
    default => ['ferm', '--remote', "${preflight_dir}/ferm.conf"],
  }

  exec { 'ferm-preflight':
    command => $command,
    # An array of arrays: an array of strings would be several commands
    unless  => [['/bin/sh', '-c', $compare, 'ferm-preflight', $ferm::config_dir]],
    path    => ['/usr/sbin', '/usr/bin', '/sbin', '/bin'],
  }

  if $ferm::service_config_file != "${ferm::config_dir}/ferm.conf" {
    file { $ferm::service_config_file:
      ensure  => 'file',
      owner   => 'root',
      group   => $ferm::config_group,
      mode    => '0640',
      content => "# Managed by Puppet (ferm)\n@include '${ferm::config_dir}/ferm.conf';\n",
      require => Exec['ferm-preflight'],
    }
  }

  if $ferm::manage_default_file and $ferm::default_file {
    file { $ferm::default_file:
      ensure  => 'file',
      owner   => 'root',
      group   => 'root',
      mode    => '0644',
      content => epp('ferm/default.epp'),
    }
  }
}
