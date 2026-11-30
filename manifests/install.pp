# @summary Installs ferm
#
# @api private
class ferm::install {
  assert_private()

  if $ferm::manage_package {
    package { $ferm::package_name:
      ensure => $ferm::package_ensure,
    }
  }
}
