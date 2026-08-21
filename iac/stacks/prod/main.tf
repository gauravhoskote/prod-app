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

  role_name       = "github-actions-fast-api-app-ecr-push"
  github_repo     = "gauravhoskote/prod-app-monorepo"
  github_branches = ["main"]

  ecr_repository_arns = [module.fast_api_app_ecr.repository_arn]
}
