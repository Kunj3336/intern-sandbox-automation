provider "docker" {
  host = "unix:///var/run/docker.sock"
}

provider "nomad" {
  address   = var.nomad_address
  secret_id = var.nomad_token
}
