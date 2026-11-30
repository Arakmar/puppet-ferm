# @summary Manages the ferm service
#
# Nothing in the module notifies it: the rules are loaded before the files
# are installed. A restart, from a resource notifying it, reloads the rules
# instead of flushing them first.
#
# @api private
class ferm::service {
  assert_private()

  if $ferm::manage_service {
    service { $ferm::service_name:
      ensure  => $ferm::service_ensure,
      enable  => $ferm::service_enable,
      restart => "/usr/bin/systemctl reload ${ferm::service_name}",
    }
  }
}
