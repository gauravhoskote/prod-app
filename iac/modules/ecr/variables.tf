variable "repository_name" {
  type = string
  description = "ECR repo name"
}

variable "allowed_pull_account_ids" {
  type = list(string)
  description = "List of AWS account IDs allowed to pull ECR image cross account"
}