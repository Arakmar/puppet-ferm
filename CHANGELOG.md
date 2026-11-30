# Changelog

All notable changes to this project will be documented in this file.

## Release 1.0.1

**Bugfixes**

* Two classes declaring rules and ordered between them (`require`, `->`)
  made a dependency cycle. The defined types now only write the preflight
  copy, installed once it is loaded.

## Release 1.0.0

First release published as `arakmar-ferm`, a rewrite of the unversioned
module of this repository (a fork of Mezcalito/puppet-ferm) for OpenVox 8
and 9, on Debian 12 and 13, Ubuntu 22.04, 24.04 and 26.04 and Arch Linux.
See the README for the upgrade.

**Breaking changes**

* Class `ferm`: `default_input_policy`, `default_output_policy`,
  `default_allow_ssh` and `default_allow_icmp` are `input_policy`,
  `output_policy`, `allow_ssh` and `allow_icmp`; `default_allow_forwarding`
  is `forward_policy`, `DROP` by default; `conf_source` is replaced by
  `manage_base_rules => false` and a ferm::snippet.
* `ferm::rule`: `host` is `saddr` and `prio` is `order`; `domain` takes an
  array instead of a string listing the domains; the parameters are typed,
  an empty list of addresses is rejected.
* `ferm::rule::custom` is `ferm::snippet`, `ferm::hook` takes `command`
  instead of `content_hook`; `ferm::macro`, `ferm::collect_rules` and the
  macros of `conf.d/defs.conf` are removed.
* The files are `rules.d/<order>-<title>.conf` and `definitions.d/`;
  `conf.d/` and `macros.d/` are no longer read. On Arch Linux, the
  configuration moves to `/etc/ferm/ferm.conf`, included by `/etc/ferm.conf`.
* A change no longer restarts the service, which flushed the rules: Puppet
  loads the rules itself. Order resources after `Class['ferm']` rather than
  `Service['ferm']`, and stop ferm with `service_ensure` rather than an
  override of the service.

**Features**

* Each configuration is written to `/etc/ferm/puppet-preflight`, checked and
  loaded by ferm, then installed: a rule ferm or the kernel rejects fails the
  run, keeps the loaded rules and the installed files, and is retried at
  each run.
* Structured matches in `ferm::rule` (`saddr`, `daddr`, `interface`,
  `outerface`, `proto`, `sport`, `dport`) with an `action`, or enclosing the
  raw statements of `rules`; `ensure`, `order`, several chains.
* `ferm::chain` (user-defined chains, policies of built-in chains,
  `@preserve` for the chains of other tools), `ferm::variable` (`@def`),
  `ferm::hook` with typed `pre`, `post` and `flush` hooks, `ferm::snippet`
  in `rules.d` or `definitions.d`.
* Base rules: `domains`, `drop_invalid`, `allow_established`,
  `allow_loopback`, `allow_ipv6_ndp` (IPv6 neighbour discovery without
  ICMP), `ssh_port`; `mod conntrack` instead of `mod state`.
* Hashes `rules`, `snippets`, `chains`, `variables` and `hooks` merged in
  Hiera.
* `/etc/default/ferm` managed on Debian and Ubuntu (`ENABLED="yes"`, which
  the package of Ubuntu 26.04 no longer sets, without cache).
* `manage_package`, `manage_service`, `service_ensure`, `service_enable`,
  `config_dir`; module data instead of `params.pp`, EPP templates, data
  types, REFERENCE.md.
* Unit tests, checks of the rendered configurations with ferm 2.5.1 and
  2.7, and Beaker acceptance tests loading the rules on each supported OS,
  with OpenVox 8 and 9.
