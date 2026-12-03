module "network" {
  source  = "./modules/network"
  team_id = var.team_id
}

module "vm" {
  source       = "./modules/vm"
  team_id      = var.team_id
  network_name = module.network.network_name
  vm_image     = var.vm_image
}

module "nomad_team" {
  source  = "./modules/nomad-team"
  team_id = var.team_id
}
