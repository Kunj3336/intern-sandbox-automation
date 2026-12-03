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

resource "docker_network" "team_net" {
  name   = "sandbox-net-${var.team_id}"
  driver = "bridge"

  labels {
    label = "managed_by"
    value = "intern-sandbox"
  }

  labels {
    label = "team"
    value = var.team_id
  }
}

output "network_name" {
  value = docker_network.team_net.name
}
