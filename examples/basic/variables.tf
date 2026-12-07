variable "location" {
  description = "Azure region of the example resources."
  type        = string
  default     = "westeurope"
}

variable "name" {
  description = "Globally unique name of the storage account."
  type        = string
  default     = "stappdevweu"
}

variable "allowed_ip_ranges" {
  description = "Public IP addresses or CIDR ranges allowed to reach the account."
  type        = set(string)
  default     = ["203.0.113.0/24"]
}
