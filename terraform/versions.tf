terraform {
  required_version = ">= 1.6.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.6.0"
    }
    nomad = {
      source  = "hashicorp/nomad"
      version = "~> 2.3.1"
    }
  }
}
