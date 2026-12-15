variable "location" {
  description = "Azure region of the example resources."
  type        = string
  default     = "westeurope"
}

variable "name" {
  description = "Globally unique name of the storage account."
  type        = string
  default     = "stlakeweu"
}

variable "partner_ip_ranges" {
  description = "Public IP addresses or CIDR ranges the partner connects from."
  type        = set(string)
  default     = ["198.51.100.0/24"]
}

variable "deployer_ip_ranges" {
  description = "Public IP addresses or CIDR ranges that run Terraform, which creates the filesystems through the Data Lake endpoint."
  type        = set(string)
  default     = ["203.0.113.0/24"]
}

variable "partner_ssh_public_key" {
  description = "Public SSH key the partner signs in with: ssh-ed25519, or ssh-rsa of 2048 bits or more."
  type        = string
  default     = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAs2KjnIFcKmWaZ1HyFDSUquNMpzRCTDpCkRL/WUL7ai partner-example-key"
}

variable "analytics_group_object_id" {
  description = "Object ID of the Entra ID group of the analytics team."
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"
}
