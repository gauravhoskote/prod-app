variable "name" {
  type        = string
  description = "Name prefix for resources created by this module"
}

variable "cidr_block" {
  type        = string
  description = "CIDR block for the VPC"
  default     = "10.0.0.0/16"
}

variable "az_count" {
  type        = number
  description = "Number of availability zones to spread public/private subnets across"
  default     = 2
}

variable "single_nat_gateway" {
  type        = bool
  description = "Use one NAT gateway for all private subnets instead of one per AZ (cheaper, less resilient to an AZ outage)"
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources created by this module"
  default = {
    project = "prodapp"
  }
}
