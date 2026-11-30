# @summary Manages the ferm firewall
#
# Installs ferm, writes its configuration under `config_dir` and keeps it
# loaded. The main file holds the base rules of the filter table (policies,
# connection tracking, loopback, ICMP, SSH) and includes the files of the
# defined types: `definitions.d` (ferm::variable, ferm::hook) before the
# base rules, `rules.d` (ferm::chain, ferm::rule, ferm::snippet) after
# them, each directory read in the order of the file names.
#
# The files are first written to `<config_dir>/puppet-preflight`, a copy
# that ferm checks and loads (`iptables-restore`, which ferm rolls back
# itself on error). Only then are they copied to `config_dir`: a rule ferm
# or the kernel rejects fails the run, leaves the loaded rules and the
# installed files as they were, and fails the next runs until it is fixed.
# The service is never restarted, which would flush the rules first: the
# installed files are what it loads at boot. Its restart command, for the
# resources notifying it, is a reload.
#
# @example A host with SSH and HTTPS open
#   class { 'ferm':
#     rules => {
#       'https' => { 'proto' => 'tcp', 'dport' => 443, 'action' => 'ACCEPT' },
#     },
#   }
#
# @example IPv4 only, without the default SSH rule
#   class { 'ferm':
#     domains   => ['ip'],
#     allow_ssh => false,
#   }
#
# @example A configuration written by hand
#   class { 'ferm':
#     manage_base_rules => false,
#   }
#   ferm::snippet { 'base':
#     order  => '00',
#     source => 'puppet:///modules/profile/ferm/base.conf',
#   }
#
# @param config_dir
#   Directory of the configuration.
# @param service_config_file
#   File loaded by the service. When it is not `<config_dir>/ferm.conf`, as
#   on Arch Linux, it includes that file.
# @param default_file
#   Settings of the init script of Debian and Ubuntu, which only starts
#   ferm with `ENABLED="yes"`, set by the module data there.
# @param manage_default_file
#   Whether to manage `default_file`, when set. Its content enables ferm,
#   without cache.
# @param config_group
#   Group of the configuration files, readable by it.
# @param config_dir_mode
#   Mode of `config_dir`.
# @param manage_package
#   Whether to install the package.
# @param package_name
#   Name of the package.
# @param package_ensure
#   Ensure value of the package.
# @param manage_service
#   Whether to manage the service. When false, the rules are checked and
#   installed but not loaded.
# @param service_name
#   Name of the service.
# @param service_ensure
#   Whether the service runs. When stopped, which flushes the rules, they
#   are checked and installed but not loaded.
# @param service_enable
#   Whether the service loads the rules at boot.
# @param domains
#   Domains of the base rules and default domains of the defined types.
#   ferm leaves the tables of the other domain alone.
# @param manage_base_rules
#   Whether the main file holds the base rules of the filter table. When
#   false, it only includes the files of the defined types.
# @param input_policy
#   Policy of the INPUT chain.
# @param forward_policy
#   Policy of the FORWARD chain.
# @param output_policy
#   Policy of the OUTPUT chain.
# @param drop_invalid
#   Whether INPUT and FORWARD drop the packets connection tracking finds
#   invalid.
# @param allow_established
#   Whether INPUT and FORWARD, and OUTPUT with a DROP policy, accept the
#   packets of the established and related connections.
# @param allow_loopback
#   Whether INPUT, and OUTPUT with a DROP policy, accept the loopback
#   interface.
# @param allow_icmp
#   Whether INPUT accepts ICMP and ICMPv6.
# @param allow_ipv6_ndp
#   Whether INPUT accepts IPv6 neighbour and router discovery when
#   `allow_icmp` is false, without which IPv6 stops working.
# @param allow_ssh
#   Whether INPUT accepts SSH on `ssh_port`. Restricting SSH to some
#   addresses takes a ferm::rule instead.
# @param ssh_port
#   Port of SSH.
# @param rules
#   ferm::rule resources, by title. Merged as a hash in Hiera.
# @param snippets
#   ferm::snippet resources, by title. Merged as a hash in Hiera.
# @param chains
#   ferm::chain resources, by title. Merged as a hash in Hiera.
# @param variables
#   ferm::variable resources, by title. Merged as a hash in Hiera.
# @param hooks
#   ferm::hook resources, by title. Merged as a hash in Hiera.
class ferm (
  Stdlib::Absolutepath $config_dir = '/etc/ferm',
  Stdlib::Absolutepath $service_config_file = "${config_dir}/ferm.conf",
  Optional[Stdlib::Absolutepath] $default_file = undef,
  Boolean $manage_default_file = true,
  String[1] $config_group = 'root',
  Stdlib::Filemode $config_dir_mode = '0750',
  Boolean $manage_package = true,
  String[1] $package_name = 'ferm',
  String[1] $package_ensure = 'installed',
  Boolean $manage_service = true,
  String[1] $service_name = 'ferm',
  Stdlib::Ensure::Service $service_ensure = 'running',
  Boolean $service_enable = true,
  Array[Ferm::Domain, 1] $domains = ['ip', 'ip6'],
  Boolean $manage_base_rules = true,
  Ferm::Policy $input_policy = 'DROP',
  Ferm::Policy $forward_policy = 'DROP',
  Ferm::Policy $output_policy = 'ACCEPT',
  Boolean $drop_invalid = true,
  Boolean $allow_established = true,
  Boolean $allow_loopback = true,
  Boolean $allow_icmp = true,
  Boolean $allow_ipv6_ndp = true,
  Boolean $allow_ssh = true,
  Stdlib::Port $ssh_port = 22,
  Hash[String[1], Hash] $rules = {},
  Hash[String[1], Hash] $snippets = {},
  Hash[String[1], Hash] $chains = {},
  Hash[String[1], Hash] $variables = {},
  Hash[String[1], Hash] $hooks = {},
) {
  contain ferm::install
  contain ferm::config
  contain ferm::service

  Class['ferm::install'] -> Class['ferm::config'] -> Class['ferm::service']

  $rules.each |$name, $attributes| {
    ferm::rule { $name:
      * => $attributes,
    }
  }

  $snippets.each |$name, $attributes| {
    ferm::snippet { $name:
      * => $attributes,
    }
  }

  $chains.each |$name, $attributes| {
    ferm::chain { $name:
      * => $attributes,
    }
  }

  $variables.each |$name, $attributes| {
    ferm::variable { $name:
      * => $attributes,
    }
  }

  $hooks.each |$name, $attributes| {
    ferm::hook { $name:
      * => $attributes,
    }
  }
}
