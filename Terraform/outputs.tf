# This creates a dict that associate each VM to its public IP adress.
# { "cloud-a" = "34.x.x.x", "cloud-b" = "35.x.x.x" } -> read by write_inventory
output "instance_ips" {
  value = {
    for name, vm in google_compute_instance.vm :
    name => vm.network_interface[0].access_config[0].nat_ip
  }
}
