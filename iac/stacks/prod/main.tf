terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

module "fast_api_app_ecr" {
  source = "../../modules/ecr"

  repository_name          = "fast-api-app"
  allowed_pull_account_ids = []
}

module "github_actions_ecr_role" {
  source = "../../modules/github-actions-ecr-role"

  role_name = "github-actions-fast-api-app-ecr-push"
  # GitHub appends the immutable owner/repo IDs (in the form "name@id") to the OIDC
  # sub claim once an account or repo has been renamed/transferred at any point in
  # its history, and keeps sending that form permanently thereafter. Confirmed via
  # CloudTrail (AssumeRoleWithWebIdentity Username field) after the plain
  # "gauravhoskote/prod-app-monorepo" form was rejected.
  github_repo     = "gauravhoskote@46561972/prod-app-monorepo@1238993938"
  github_branches = ["main"]

  ecr_repository_arns = [module.fast_api_app_ecr.repository_arn]
}
