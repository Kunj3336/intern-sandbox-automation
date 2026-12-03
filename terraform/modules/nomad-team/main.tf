terraform {
  required_providers {
    nomad = {
      source = "hashicorp/nomad"
    }
  }
}

variable "team_id" {
  type = string
}

resource "nomad_namespace" "team_ns" {
  name        = var.team_id
  description = "Isolated intern sandbox namespace for ${var.team_id}"
}

resource "nomad_acl_policy" "team_policy" {
  name        = "team-${var.team_id}-policy"
  description = "Scoped write access for ${var.team_id} namespace only"

  rules_hcl = <<-EOT
    namespace "${nomad_namespace.team_ns.name}" {
      policy = "write"
    }
  EOT
}

resource "nomad_acl_token" "team_token" {
  name     = "team-${var.team_id}-token"
  type     = "client"
  policies = [nomad_acl_policy.team_policy.name]
}

output "namespace_name" {
  value = nomad_namespace.team_ns.name
}

output "acl_policy_name" {
  value = nomad_acl_policy.team_policy.name
}
