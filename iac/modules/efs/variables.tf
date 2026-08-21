variable "name" {
  type        = string
  description = "Name prefix for resources created by this module"
}

variable "vpc_id" {
  type        = string
  description = "VPC the EFS mount targets and security group are created in"
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets to create EFS mount targets in - one per subnet/AZ the mounting tasks run in"
}

variable "allowed_cidr_blocks" {
  type        = list(string)
  description = "CIDR blocks allowed to mount this file system over NFS (port 2049)"
}

variable "access_point_path" {
  type        = string
  description = "Root directory the access point exposes to mounting containers"
  default     = "/data"
}

variable "posix_uid" {
  type        = number
  description = "POSIX uid enforced for the access point's root directory and files created under it"
  default     = 1000
}

variable "posix_gid" {
  type        = number
  description = "POSIX gid enforced for the access point's root directory and files created under it"
  default     = 1000
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources created by this module"
  default = {
    project = "prodapp"
  }
}
