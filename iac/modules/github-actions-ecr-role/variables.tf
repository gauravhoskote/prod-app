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

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources created by this module"
  default = {
    project = "prodapp"
  }
}
