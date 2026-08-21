variable "service_name" {
  type        = string
  description = "Name of the ECS service (also used as the task definition family)"
}

variable "cluster_id" {
  type        = string
  description = "ARN or name of the ECS cluster to run this service on"
}

variable "container_name" {
  type        = string
  description = "Name of the app container within the task definition"
}

variable "container_image" {
  type        = string
  description = "Initial container image (e.g. \"<repo-url>:latest\"). Only used to seed the first task definition revision - deploys thereafter register new revisions and update the service outside Terraform, so this module ignores drift on the running task definition."
}

variable "container_definitions_template" {
  type        = string
  description = "Path to a container definitions JSON template (see iac/container_definitions/), rendered with templatefile. Standard vars available to it: container_name, image, container_port, environment, secrets, log_group_name, aws_region."
}

variable "container_definitions_extra_vars" {
  type        = map(any)
  description = "Additional template vars to pass to container_definitions_template, beyond the standard set this module always provides"
  default     = {}
}

variable "container_port" {
  type        = number
  description = "Port the app container listens on"
}

variable "cpu" {
  type        = number
  description = "Fargate task-level vCPU units (e.g. 256 = 0.25 vCPU)"
  default     = 256
}

variable "memory" {
  type        = number
  description = "Fargate task-level memory in MiB"
  default     = 512
}

variable "desired_count" {
  type        = number
  description = "Number of task instances to run"
  default     = 1
}

variable "vpc_id" {
  type        = string
  description = "VPC the service's security group is created in"
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets the service's tasks run in"
}

variable "assign_public_ip" {
  type        = bool
  description = "Whether tasks get a public IP (needed if subnets are public and there's no NAT gateway for pulling images)"
  default     = false
}

variable "ingress_security_group_ids" {
  type        = list(string)
  description = "Security groups (e.g. an ALB's) allowed to reach the container port"
  default     = []
}

variable "ingress_cidr_blocks" {
  type        = list(string)
  description = "CIDR blocks allowed to reach the container port directly, in addition to ingress_security_group_ids"
  default     = []
}

variable "target_group_arn" {
  type        = string
  description = "Optional ALB/NLB target group ARN to register tasks with"
  default     = null
}

variable "health_check_grace_period_seconds" {
  type        = number
  description = "Grace period before failed ELB health checks can restart tasks; only applies when target_group_arn is set"
  default     = 60
}

variable "environment" {
  type        = list(object({
    name  = string
    value = string
  }))
  description = "Plain environment variables for the app container"
  default     = []
}

variable "secrets" {
  type        = list(object({
    name      = string
    value_from = string
  }))
  description = "Secrets injected into the app container from SSM Parameter Store or Secrets Manager"
  default     = []
}

variable "efs_volumes" {
  type = list(object({
    name            = string
    file_system_id  = string
    access_point_id = string
  }))
  description = "EFS volumes to mount into the task. \"name\" must match the sourceVolume a container's mountPoints reference in container_definitions_template."
  default     = []
}

variable "task_role_arn" {
  type        = string
  description = "Optional IAM role ARN the app itself assumes (for calling other AWS services); the execution role used to pull the image and write logs is created by this module regardless"
  default     = null
}

variable "log_retention_days" {
  type        = number
  description = "CloudWatch Logs retention for the container's log group"
  default     = 14
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources created by this module"
  default = {
    project = "prodapp"
  }
}
