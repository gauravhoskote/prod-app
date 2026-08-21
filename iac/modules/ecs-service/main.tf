resource "aws_cloudwatch_log_group" "this" {
  name              = "/ecs/${var.service_name}"
  retention_in_days = var.log_retention_days
  tags              = var.tags
}

resource "aws_security_group" "this" {
  name_prefix = "${var.service_name}-"
  description = "ECS service ${var.service_name}"
  vpc_id      = var.vpc_id
  tags        = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "from_security_groups" {
  # Keyed by index rather than toset(var.ingress_security_group_ids): the security
  # group ARN can be a not-yet-created resource's output (e.g. an ALB's), and
  # for_each needs its keys known at plan time even when values aren't.
  for_each = { for idx, sg_id in var.ingress_security_group_ids : idx => sg_id }

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = each.value
  from_port                    = var.container_port
  to_port                      = var.container_port
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "from_cidr_blocks" {
  for_each = toset(var.ingress_cidr_blocks)

  security_group_id = aws_security_group.this.id
  cidr_ipv4          = each.value
  from_port          = var.container_port
  to_port            = var.container_port
  ip_protocol        = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.this.id
  cidr_ipv4          = "0.0.0.0/0"
  ip_protocol        = "-1"
}

resource "aws_ecs_task_definition" "this" {
  family                   = var.service_name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = tostring(var.cpu)
  memory                   = tostring(var.memory)
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = var.task_role_arn
  tags                     = var.tags

  container_definitions = local.container_definitions

  dynamic "volume" {
    for_each = var.efs_volumes
    content {
      name = volume.value.name
      efs_volume_configuration {
        file_system_id     = volume.value.file_system_id
        transit_encryption = "ENABLED"
        authorization_config {
          access_point_id = volume.value.access_point_id
          # Mount is gated by network reachability (the EFS module's security group)
          # and the access point's POSIX permissions, not IAM - keeps this module from
          # needing to own a task role just for EFS. Revisit if that's not enough
          # isolation for a given deployment.
          iam = "DISABLED"
        }
      }
    }
  }

  # Deploys land as new revisions registered outside Terraform (by the CI pipeline),
  # so the family/definition Terraform creates here is only the initial seed.
  lifecycle {
    ignore_changes = [container_definitions]
  }
}

resource "aws_ecs_service" "this" {
  name            = var.service_name
  cluster         = var.cluster_id
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"
  tags            = var.tags

  health_check_grace_period_seconds = var.target_group_arn != null ? var.health_check_grace_period_seconds : null

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [aws_security_group.this.id]
    assign_public_ip = var.assign_public_ip
  }

  dynamic "load_balancer" {
    for_each = var.target_group_arn != null ? [var.target_group_arn] : []
    content {
      target_group_arn = load_balancer.value
      container_name    = var.container_name
      container_port    = var.container_port
    }
  }

  # The CI pipeline deploys by registering a new task definition revision and
  # updating the service directly - Terraform shouldn't fight it back to the
  # revision it originally created.
  lifecycle {
    ignore_changes = [task_definition]
  }
}
