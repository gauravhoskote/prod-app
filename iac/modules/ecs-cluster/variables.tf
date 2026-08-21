variable "cluster_name" {
  type        = string
  description = "Name of the ECS cluster"
}

variable "container_insights" {
  type        = bool
  description = "Whether to enable CloudWatch Container Insights for the cluster"
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources created by this module"
  default = {
    project = "prodapp"
  }
}
