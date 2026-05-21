variable "project_name" {
  description = "Short identifier used in resource names. Should match the main deployment's project_name."
  type        = string
  default     = "velo"
}

variable "location" {
  description = "Azure region for the state storage resources. Should match the main deployment's location."
  type        = string
  default     = "East US"
}

variable "tags" {
  description = "Tags applied to the state storage resources."
  type        = map(string)
  default = {
    ManagedBy = "Terraform"
    Purpose   = "TerraformState"
  }
}
