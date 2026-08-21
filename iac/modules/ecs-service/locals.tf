data "aws_region" "current" {}

locals {
  container_definitions = templatefile(var.container_definitions_template, merge(
    {
      container_name = var.container_name
      image          = var.container_image
      container_port = var.container_port
      environment    = var.environment
      secrets        = [for s in var.secrets : { name = s.name, valueFrom = s.value_from }]
      log_group_name = aws_cloudwatch_log_group.this.name
      aws_region     = data.aws_region.current.name
    },
    var.container_definitions_extra_vars
  ))
}
