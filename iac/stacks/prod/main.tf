# All infra commented out to bring cost to zero. Uncommenting and applying again
# creates brand-new resources (not the same ones resumed) - notably the Qdrant EFS
# data and the ALB's DNS name do NOT survive this. 
/*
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

  ecs_cluster_name       = module.ecs_cluster.cluster_name
  ecs_service_name       = module.fast_api_app_ecs_service.service_name
  ecs_execution_role_arn = module.fast_api_app_ecs_service.execution_role_arn
}

module "vpc" {
  source = "../../modules/vpc"

  name = "prod"
}

module "fast_api_app_alb" {
  source = "../../modules/alb"

  name              = "fast-api-app"
  vpc_id            = module.vpc.vpc_id
  subnet_ids        = module.vpc.public_subnet_ids
  target_port       = 8080
  health_check_path = "/health"
}

module "ecs_cluster" {
  source = "../../modules/ecs-cluster"

  cluster_name = "prod"
}

module "qdrant_efs" {
  source = "../../modules/efs"

  name                = "fast-api-app-qdrant"
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_cidr_blocks = [module.vpc.cidr_block]
  access_point_path   = "/qdrant-storage"
}

module "fast_api_app_ecs_service" {
  source = "../../modules/ecs-service"

  service_name    = "fast-api-app"
  cluster_id      = module.ecs_cluster.cluster_id
  container_name  = "fast-api-app"
  container_image = "${module.fast_api_app_ecr.repository_url}:latest"
  container_port  = 8080

  # Shared across both containers in the task (fast-api-app + the qdrant sidecar) -
  # the 256/512 default sized for fast-api-app alone isn't enough headroom for both.
  cpu    = 512
  memory = 1024

  environment = [
    { name = "QDRANT_URL", value = "http://localhost:6333" },
  ]

  efs_volumes = [
    {
      name            = "qdrant-storage"
      file_system_id  = module.qdrant_efs.file_system_id
      access_point_id = module.qdrant_efs.access_point_id
    },
  ]

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  ingress_security_group_ids = [module.fast_api_app_alb.security_group_id]
  target_group_arn           = module.fast_api_app_alb.target_group_arn

  container_definitions_template = abspath("${path.module}/../../container_definitions/prod/fast-api-app.json.tpl")
}
*/
