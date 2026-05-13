################################################################################
# Module: resource_group — Input Variables
################################################################################

variable "prefix" {
  description = "Naming prefix applied to the resource group (e.g. 'velo-dev')."
  type        = string
}

variable "location" {
  description = "Azure region in which the resource group is created."
  type        = string
}

variable "tags" {
  description = "Tags to apply to the resource group."
  type        = map(string)
  default     = {}
}
