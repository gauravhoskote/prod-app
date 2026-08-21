[
  {
    "name": "${container_name}",
    "image": "${image}",
    "essential": true,
    "portMappings": [
      {
        "containerPort": ${container_port},
        "protocol": "tcp"
      }
    ],
    "environment": ${jsonencode(environment)},
    "secrets": ${jsonencode(secrets)},
    "dependsOn": [
      {
        "containerName": "qdrant",
        "condition": "START"
      }
    ],
    "logConfiguration": {
      "logDriver": "awslogs",
      "options": {
        "awslogs-group": "${log_group_name}",
        "awslogs-region": "${aws_region}",
        "awslogs-stream-prefix": "ecs"
      }
    }
  },
  {
    "name": "qdrant",
    "image": "qdrant/qdrant:latest",
    "essential": true,
    "portMappings": [
      {
        "containerPort": 6333,
        "protocol": "tcp"
      },
      {
        "containerPort": 6334,
        "protocol": "tcp"
      }
    ],
    "mountPoints": [
      {
        "sourceVolume": "qdrant-storage",
        "containerPath": "/qdrant/storage",
        "readOnly": false
      }
    ],
    "logConfiguration": {
      "logDriver": "awslogs",
      "options": {
        "awslogs-group": "${log_group_name}",
        "awslogs-region": "${aws_region}",
        "awslogs-stream-prefix": "ecs-qdrant"
      }
    }
  }
]
