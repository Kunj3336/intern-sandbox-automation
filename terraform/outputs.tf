output "team_id" {
  value = var.team_id
}

output "network_name" {
  value = module.network.network_name
}

output "vm_container_name" {
  value = module.vm.container_name
}

output "vm_ip_address" {
  value = module.vm.ip_address
}

output "nomad_namespace" {
  value = module.nomad_team.namespace_name
}

output "nomad_acl_policy" {
  value = module.nomad_team.acl_policy_name
}
