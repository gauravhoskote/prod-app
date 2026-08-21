variable "name" {
  type        = string
  description = "Name prefix for resources created by this module"
}

variable "vpc_id" {
  type        = string
  description = "VPC the ALB and target group are created in"
}

variable "subnet_ids" {
  type        = list(string)
  description = "Public subnets the ALB is deployed across"
}

variable "target_port" {
  type        = number
  description = "Port the target group forwards traffic to (the container port)"
}

variable "target_protocol" {
  type        = string
  description = "Protocol the target group uses to talk to targets"
  default     = "HTTP"
}

variable "health_check_path" {
  type        = string
  description = "Path the target group health check requests"
  default     = "/"
}

variable "certificate_arn" {
  type        = string
  description = "ACM certificate ARN for an HTTPS listener. When set, the HTTP listener redirects to HTTPS instead of forwarding directly."
  default     = null
}

variable "ingress_cidr_blocks" {
  type        = list(string)
  description = "CIDR blocks allowed to reach the ALB's listeners"
  default     = ["0.0.0.0/0"]
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources created by this module"
  default = {
    project = "prodapp"
  }
}
