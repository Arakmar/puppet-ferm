# Applied on each acceptance node before the tests: the iptables tools read
# the rules back, and the init script of Debian and Ubuntu needs the LSB
# functions, which the minimal images may lack.
package { 'iptables':
  ensure => installed,
}

if $facts['os']['family'] == 'Debian' {
  package { 'sysvinit-utils':
    ensure => installed,
  }
}
