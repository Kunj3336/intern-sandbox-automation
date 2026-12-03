terraform {
  required_providers {
    docker = {
      source = "kreuzwerker/docker"
    }
  }
}

variable "team_id" {
  type = string
}

variable "network_name" {
  type = string
}

variable "vm_image" {
  type = string
}

resource "docker_image" "sandbox_ubuntu" {
  name         = var.vm_image
  keep_locally = true
}

resource "docker_container" "team_vm" {
  name    = "sandbox-vm-${var.team_id}"
  image   = docker_image.sandbox_ubuntu.image_id
  command = ["sleep", "infinity"]

  networks_advanced {
    name = var.network_name
  }

  labels {
    label = "managed_by"
    value = "intern-sandbox"
  }

  labels {
    label = "team"
    value = var.team_id
  }
}

output "container_name" {
  value = docker_container.team_vm.name
}

output "ip_address" {
  value = one(docker_container.team_vm.network_data).ip_address
}
