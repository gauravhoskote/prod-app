# Commented out alongside main.tf - these all reference modules that no longer exist.
/*
output "fast_api_app_ecr_repository_url" {
  value = module.fast_api_app_ecr.repository_url
}

output "fast_api_app_ecr_repository_arn" {
  value = module.fast_api_app_ecr.repository_arn
}

output "github_actions_role_arn" {
  value = module.github_actions_ecr_role.role_arn
}

output "fast_api_app_url" {
  value = "http://${module.fast_api_app_alb.alb_dns_name}"
}
*/
