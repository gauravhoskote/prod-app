variable "role_name" {
  type        = string
  description = "Name of the IAM role GitHub Actions assumes"
}

variable "github_repo" {
  type        = string
  description = "GitHub repo allowed to assume this role, as \"owner/repo\". If the owner or repo has ever been renamed/transferred, GitHub permanently sends \"owner@ownerId/repo@repoId\" in the OIDC sub claim instead - check CloudTrail's AssumeRoleWithWebIdentity Username field on an AccessDenied event if plain \"owner/repo\" is rejected."
}

variable "github_branches" {
  type        = list(string)
  description = "Branches allowed to assume this role (workflow must run on one of these refs)"
  default     = ["main"]
}

variable "create_oidc_provider" {
  type        = bool
  description = "Whether to create the GitHub Actions OIDC provider. Set to false and pass oidc_provider_arn if one already exists in this account (it's an account-wide singleton)."
  default     = true
}

variable "oidc_provider_arn" {
  type        = string
  description = "ARN of an existing GitHub Actions OIDC provider. Required when create_oidc_provider is false."
  default     = null
}

variable "ecr_repository_arns" {
  type        = list(string)
  description = "ECR repository ARNs this role is allowed to push images to"
}

variable "ecs_cluster_name" {
  type        = string
  description = "Name of the ECS cluster this role can deploy to. When set (along with ecs_service_name), the role also gets permission to register task definitions and update that one service."
  default     = null
}

variable "ecs_service_name" {
  type        = string
  description = "Name of the ECS service this role can deploy to. Required when ecs_cluster_name is set."
  default     = null
}

variable "ecs_execution_role_arn" {
  type        = string
  description = "ARN of the task execution role the new task definition revision uses; the role needs iam:PassRole for it to call RegisterTaskDefinition. Required when ecs_cluster_name is set."
  default     = null
}

variable "ecs_task_role_arn" {
  type        = string
  description = "ARN of the task role (if any) the new task definition revision uses"
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources created by this module"
  default = {
    project = "prodapp"
  }
}
