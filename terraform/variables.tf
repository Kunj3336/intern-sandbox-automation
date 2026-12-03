variable "team_id" {
  description = "Validated intern team identifier (e.g., lab-team-03)"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$", var.team_id))
    error_message = "team_id must be 3-32 lowercase alphanumeric characters or hyphens."
  }
}

variable "lab_environment" {
  description = "Explicit environment guard; must equal 'disposable-lab'"
  type        = string
  default     = "disposable-lab"

  validation {
    condition     = var.lab_environment == "disposable-lab"
    error_message = "Safety guard: lab_environment must be 'disposable-lab'."
  }
}

variable "nomad_address" {
  description = "Local lab Nomad HTTP endpoint"
  type        = string
  default     = "http://127.0.0.1:4646"
}

variable "nomad_token" {
  description = "Local lab Nomad management token"
  type        = string
  sensitive   = true
}

variable "vm_image" {
  description = "Base container image representing the team sandbox VM"
  type        = string
  default     = "ubuntu:24.04"
}
