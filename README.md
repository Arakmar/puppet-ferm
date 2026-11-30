# ferm

[![CI](https://github.com/Arakmar/puppet-ferm/actions/workflows/ci.yml/badge.svg)](https://github.com/Arakmar/puppet-ferm/actions/workflows/ci.yml)
[![Puppet Forge](https://img.shields.io/puppetforge/v/arakmar/ferm.svg)](https://forge.puppet.com/modules/arakmar/ferm)

## Table of contents

1. [Description](#description)
1. [Setup](#setup)
1. [Usage](#usage)
    * [Base rules](#base-rules)
    * [Rules](#rules)
    * [Chains](#chains)
    * [Variables, hooks and snippets](#variables-hooks-and-snippets)
    * [Hiera](#hiera)
    * [Exported rules](#exported-rules)
    * [Checking and loading](#checking-and-loading)
1. [Upgrading from the previous module](#upgrading-from-the-previous-module)
1. [Limitations](#limitations)
1. [Development](#development)

## Description

This module installs [ferm](http://ferm.foo-projects.org/), the frontend of
iptables and ip6tables, and manages its configuration: base rules for the
filter table, and defined types for rules, chains, variables, hooks and raw
snippets of the ferm language, in both IPv4 and IPv6.

Puppet checks and loads each new configuration before installing it: a rule
ferm or the kernel rejects fails the run and leaves the loaded rules and the
installed files as they were. The rules are never flushed to apply a change.

## Setup

### Requirements

* OpenVox 8 or 9.
* [puppetlabs/stdlib](https://forge.puppet.com/modules/puppetlabs/stdlib)
  9.x or 10.x.
* systemd and the ferm package of the distribution:

  | Distribution            | ferm  | Configuration loaded by the service |
  |-------------------------|-------|-------------------------------------|
  | Debian 12 and 13        | 2.5.1 | `/etc/ferm/ferm.conf`               |
  | Ubuntu 22.04 and 24.04  | 2.5.1 | `/etc/ferm/ferm.conf`               |
  | Ubuntu 26.04            | 2.7   | `/etc/ferm/ferm.conf`               |
  | Arch Linux              | 2.7   | `/etc/ferm.conf`                    |

### What ferm affects

* the ferm package and service;
* `/etc/ferm`: `ferm.conf`, `definitions.d/` and `rules.d/`, both purged of
  the files Puppet does not manage, and `puppet-preflight/`, the copy
  Puppet checks first;
* `/etc/default/ferm` on Debian and Ubuntu, `/etc/ferm.conf` on Arch Linux;
* the tables of iptables and ip6tables (filter, and the others the rules
  use) of the domains in use: ferm replaces them whole at each load, but for
  the chains it preserves.

### Beginning with ferm

```puppet
include ferm
```

Drops what INPUT and FORWARD do not accept, which by default is the
traffic of the established connections, the loopback interface, ICMP and
ICMPv6, and SSH on port 22, in IPv4 and IPv6.

## Usage

### Base rules

The main file holds the base rules of the filter table:

```puppet
class { 'ferm':
  domains        => ['ip', 'ip6'],
  input_policy   => 'DROP',
  forward_policy => 'DROP',
  output_policy  => 'ACCEPT',
  allow_icmp     => true,
  allow_ssh      => true,
  ssh_port       => 22,
}
```

* `drop_invalid` and `allow_established` drop the invalid packets and
  accept the established connections in INPUT and FORWARD, and in OUTPUT
  with a DROP policy, which also accepts the loopback interface
  (`allow_loopback`).
* Without ICMP (`allow_icmp => false`), IPv6 neighbour and router discovery
  stay accepted (`allow_ipv6_ndp`), without which IPv6 stops working.
* `allow_ssh => false` leaves SSH to a ferm::rule, to allow it from some
  addresses only. Mind the agent run that loads it: the rule allowing SSH
  has to be in the same catalogue.
* `manage_base_rules => false` leaves the main file with its two includes
  only, for a configuration written by hand in a snippet.

### Rules

A ferm::rule writes `rules.d/<order>-<title>.conf`, loaded after the base
rules in the order of the file names (`order`, `50` by default). Its
structured parameters match the packets, then `action` gives their verdict:

```puppet
ferm::rule { 'https':
  saddr     => ['192.0.2.0/24', '2001:db8::/32'],
  interface => 'eth0',
  proto     => 'tcp',
  dport     => [80, 443],
  action    => 'ACCEPT',
}
```

* `saddr`, `daddr`, `interface`, `outerface`, `proto`, `sport` and `dport`
  take a value or a list, which makes ferm repeat the rule for each value.
  Ports are numbers, ranges (`'6800:7300'`) or service names.
* `domain` defaults to the `domains` of the class. In both domains, ferm
  keeps the addresses of each family in its own domain and leaves a rule
  out of a domain where none of its addresses remains.
* `action` is a target without option (`ACCEPT`, `DROP`, `REJECT`,
  `RETURN`, `NOTRACK`, `MASQUERADE`, `LOG`) or a chain to jump to.
* `table` (`filter`) and `chain` (`INPUT`, or a list of chains) place the
  rule.

Instead of `action`, `rules` holds raw statements of the ferm language, for
the targets with options, the other matches or several statements; the
structured parameters then enclose them in a block:

```puppet
ferm::rule { 'port-forwarding':
  domain    => 'ip',
  table     => 'nat',
  chain     => 'PREROUTING',
  interface => 'eth0',
  proto     => 'tcp',
  dport     => 8080,
  rules     => 'DNAT to 192.0.2.10:80',
}

ferm::rule { 'keepalived':
  interface => 'eth1',
  rules     => [
    'proto vrrp daddr 224.0.0.18 ACCEPT',
    'proto tcp mod conntrack ctorigdstport 4123 ACCEPT',
  ],
}
```

A statement ends with `;`, added when missing, or with a block (`}`).

### Chains

```puppet
# A user-defined chain, which rules fill or jump to
ferm::chain { 'DOCKER-USER': }

# The policy of a built-in chain of another table
ferm::chain { 'nat-postrouting':
  domain => 'ip',
  table  => 'nat',
  chain  => 'POSTROUTING',
  policy => 'ACCEPT',
}

# Chains filled by other tools, kept as they are at each load
ferm::chain { 'docker':
  chain    => ['DOCKER', 'DOCKER-ISOLATION-STAGE-1', 'DOCKER-ISOLATION-STAGE-2'],
  preserve => true,
}
```

The chains come first in `rules.d` (order `00`). No rule may use a
preserved chain. ferm 2.5.1 does not take the regular expressions of
`@preserve`.

### Variables, hooks and snippets

```puppet
# @def $TRUSTED = (192.0.2.0/24 2001:db8::/64);
ferm::variable { 'TRUSTED':
  value => ['192.0.2.0/24', '2001:db8::/64'],
}

ferm::rule { 'nrpe':
  saddr  => '$TRUSTED',
  proto  => 'tcp',
  dport  => 5666,
  action => 'ACCEPT',
}

# Run before ferm loads the rules
ferm::hook { 'ipset':
  type    => 'pre',
  command => 'ipset restore -exist -file /etc/ipset.conf',
}

# Any configuration, as given
ferm::snippet { 'block-attacks':
  order  => '10',
  source => 'puppet:///modules/profile/ferm/block-attacks.conf',
}
```

Variables and hooks go to `definitions.d`, loaded before the base rules, as
snippets with `section => 'definitions'` (for the functions of `@def &NAME`).
A variable with an empty list makes ferm write no rule with it. The hooks
run when the rules load, `flush` ones when the service stops them.

### Hiera

The class creates the resources of its hashes, merged across the hierarchy:

```yaml
ferm::allow_ssh: false
ferm::variables:
  ADMINS:
    value:
      - '192.0.2.10'
      - '2001:db8::10'
ferm::rules:
  ssh:
    order: '02'
    saddr: '$ADMINS'
    proto: 'tcp'
    dport: 22
    action: 'ACCEPT'
ferm::chains:
  DOCKER-USER: {}
```

### Exported rules

The rules a host opens on another can be exported and collected:

```puppet
@@ferm::rule { "backup-${facts['networking']['fqdn']}":
  saddr  => $facts['networking']['ip'],
  proto  => 'tcp',
  dport  => 22,
  action => 'ACCEPT',
  tag    => 'backup.example.org',
}

# on backup.example.org
Ferm::Rule <<| tag == $trusted['certname'] |>>
```

### Checking and loading

Each file is written to `/etc/ferm/puppet-preflight` first. As long as that
copy differs from `/etc/ferm`, `Exec[ferm-preflight]` loads it with ferm,
whose `iptables-restore` call replaces the tables at once and which rolls
back by itself on error, then the files are installed. So:

* a rule ferm (syntax) or the kernel (an unknown port, target or chain)
  rejects fails the run with the error of ferm, the loaded rules and
  `/etc/ferm` stay as they were, and the next runs fail until it is fixed;
* `/etc/ferm`, which the service loads at boot, always holds the last
  configuration that loaded;
* the service is never restarted, which would flush the rules: its
  `restart` command, for the resources notifying it, is a reload. To order
  a resource after the rules are loaded, require `Class['ferm']`.

With `service_ensure => 'stopped'` (the service flushes the rules) or
`manage_service => false`, Puppet checks the syntax (`ferm --remote`) and
installs the files without loading them.

## Upgrading from the previous module

This module replaces the unversioned module of this repository (`ferm`, a
fork of Mezcalito/puppet-ferm, `jrmc-ferm` in some Puppetfiles), whose
interface changed:

| Previous module | This module |
|-----------------|-------------|
| `default_input_policy`, `default_output_policy` | `input_policy`, `output_policy` |
| `default_allow_forwarding => true` / `false` | `forward_policy => 'ACCEPT'` / `'DROP'` (`DROP` by default) |
| `default_allow_ssh`, `default_allow_icmp` | `allow_ssh`, `allow_icmp` (IPv6 neighbour discovery stays accepted, `allow_ipv6_ndp`) |
| `conf_source` | `manage_base_rules => false` and a ferm::snippet at order `00`, without the `@include` lines |
| ferm::rule `host` | `saddr`; an empty list is rejected, leave it out for any source |
| ferm::rule `prio` | `order` |
| ferm::rule `domain => 'ip ip6'` | `domain => ['ip', 'ip6']` |
| ferm::rule `rules`, `interface`, `table`, `chain`, `description` | unchanged; `interface` also takes a list |
| ferm::rule::custom (`content`, `source`, `prio`) | ferm::snippet (`content`, `source`, `order`) |
| ferm::hook `type`, `content_hook` | `type`, `command` |
| ferm::macro, the macros of `conf.d/defs.conf` | ferm::variable, or a snippet with `section => 'definitions'` |
| ferm::collect_rules | `Ferm::Rule <<\| tag == '<tag>' \|>>` |
| `rules.d/<prio>_<title>`, `conf.d/`, `macros.d/` | `rules.d/<order>-<title>.conf`, `definitions.d/`; delete the two old directories |
| `/etc/ferm.conf` on Arch Linux | `/etc/ferm/ferm.conf`, included by `/etc/ferm.conf` |
| a restart, which flushed the rules, at each change | a check and a load, never a flush |
| `Service['ferm']` to order after the rules | `Class['ferm']` |
| `Service <\| title == 'ferm' \|> { ensure => 'stopped' }` | `service_ensure => 'stopped'` |

The file names keep the order of the previous ones: `02_ssh` becomes
`02-ssh.conf`, and the titles still sort within an order, but for a title
followed by `-`, which now comes first: `02-web-admin.conf` before
`02-web.conf`. A title's characters but letters, digits, `_`, `.` and `-`
become `_`.

## Limitations

* ferm is no longer developed upstream: 2.7, of 2022, is its last release.
  It writes the tables of the legacy iptables backend whenever its tools are
  installed, as on all the supported distributions, while Docker, libvirt or
  fail2ban use the nftables backend by default: preserving their chains
  needs them on the legacy backend too. Linux 6.17 and later only build the
  legacy tables with `CONFIG_NETFILTER_XTABLES_LEGACY`.
* Host names in rules are resolved when the rules load: at boot, before the
  network is up, the load fails and the host starts without rules.
* Between the installation of the package and the first load, the default
  rules of the package apply for a few seconds on Debian and Ubuntu.
* The packages of Debian 12 and 13 and Ubuntu 22.04 and 24.04 give
  `/etc/ferm` to `root:adm` at each upgrade: the module data uses that
  group there.
* Supported distributions are those with a ferm package; RedHat and its
  rebuilds have none.

## Development

The tooling is the one of Vox Pupuli
([voxpupuli-test](https://github.com/voxpupuli/voxpupuli-test) and
[voxpupuli-release](https://github.com/voxpupuli/voxpupuli-release)) and runs
on OpenVox, set `OPENVOX_GEM_VERSION` to pick its version:

```
bundle install
bundle exec rake validate lint check rubocop
bundle exec rake parallel_spec
bundle exec rake strings:generate:reference
bundle exec rake module:build
```

When ferm is installed, the unit tests also check the rendered
configurations with `ferm --remote`, which needs no root (the examples
tagged `ferm`, left out otherwise); point `FERM` at another executable to
test another release, and set `FERM_VALIDATE` to fail rather than leave
them out when it is missing.

The acceptance tests run with
[voxpupuli-acceptance](https://github.com/voxpupuli/voxpupuli-acceptance) in
privileged containers, here on Debian 13 with OpenVox 9, and load the rules
in the kernel of the host: run them in a disposable environment, with
rootless podman.

```
BEAKER_HYPERVISOR=container_podman BEAKER_SETFILE=debian13-64 BEAKER_PUPPET_COLLECTION=openvox9 bundle exec rake beaker
```

GitHub Actions run the static validations, RuboCop, a REFERENCE.md freshness
check and the unit tests on OpenVox 8 (Ruby 3.2) and 9 (Ruby 4.0) on every pull
request, push to `master` and once a month through the
[Vox Pupuli](https://github.com/voxpupuli/gha-puppet) reusable workflow,
check the rendered configurations with the ferm of Ubuntu 24.04 (2.5.1) and
ferm 2.7, and run the acceptance tests on each supported OS with OpenVox 8
and 9 (Arch Linux with its own Puppet package), the matrices being built
from `metadata.json` (`.github/workflows/ci.yml`). The acceptance job loads
the modules of the iptables tables on the runner first: the containers
cannot, and the runners lack the IPv6 ones.

Pushing a `v<version>` tag runs the CI on the tagged commit, then publishes
the module to the Puppet Forge and creates a GitHub release through the Vox
Pupuli reusable release workflow (`.github/workflows/release.yml`). The
repository needs a `release` environment and the `PUPPET_FORGE_USERNAME` and
`PUPPET_FORGE_API_KEY` secrets; bump `metadata.json` to the tagged version
first.

This module is licensed under the GPL-3.0-or-later license, see
[LICENSE](LICENSE). It started as a fork of
[Mezcalito/puppet-ferm](https://github.com/Mezcalito/puppet-ferm).
