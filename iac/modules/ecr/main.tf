resource "aws_ecr_repository" "this"{
    name = var.repository_name
    image_tag_mutability = "MUTABLE"
    image_scanning_configuration {
      scan_on_push = true
    }
    tags = tomap({project = "prodapp"})
}


resource "aws_ecr_lifecycle_policy" "this" {
    repository = aws_ecr_repository.this.name
    policy = jsonencode({
        rules = [
            {
                rulePriority = 1
                description = "Keep last 10 tagged images"
                selection = {
                    tagStatus = "tagged"
                    tagPrefixList = ["20"]
                    countType = "imageCountMoreThan"
                    countNumber = 20
                }
                action = {
                    type = "expire"
                }
            },
            {
                rulePriority = 2
                description = "Expire untagged images older than 7 days"
                selection = {
                    tagStatus = "untagged"
                    tagPrefixList = ["20"]
                    countType = "sinceImagePushed"
                    countUnit = "days"
                    countNumber = 7
                }
                action = {
                    type = "expire"
                }
            }
        ]
    }
    )
}



data "aws_iam_policy_document" "cross_account_pull" {
    count = length(var.allowed_pull_account_ids) > 0 ? 1 : 0
    statement {
      sid = "AllowedCrossAccountPull"
      effect = "Allow"
      principals {
        type = "AWS"
        identifiers = [for id in var.allowed_pull_account_ids : "arn:aws:iam::${id}:root"]
      }
      actions = [
        "ecr:BatchCheckLayerAvailability",
        "ecr:BatchGetImage",
        "ecr:GetDownloadUrlForLayer"
      ]
    }
}


resource "aws_ecr_repository_policy" "cross_account_pull" {
    count = length(var.allowed_pull_account_ids) > 0 ? 1 : 0
    repository = aws_ecr_repository.this.name
    policy = data.aws_iam_policy_document.cross_account_pull[0].json
}

