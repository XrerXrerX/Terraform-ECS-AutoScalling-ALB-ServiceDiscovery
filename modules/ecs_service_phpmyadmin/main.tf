resource "aws_ecs_task_definition" "this" {
  family                   = "ld-hijau-phpmyadmin"
  requires_compatibilities = ["EC2"]
  network_mode             = "awsvpc"
  execution_role_arn       = var.execution_role_arn
  task_role_arn           = var.task_role_arn

  container_definitions = jsonencode([
    {
      name      = "phpmyadmin"
      image     = var.image_phpmyadmin
      memory    = 512
      cpu       = 256
      essential = true
      portMappings = [
        { containerPort = 80 }
      ]
      environment = [
        { name = "PMA_HOST", value = var.mysql_host },
        { name = "MYSQL_ROOT_PASSWORD", value = var.mysql_root_password },
        { name = "APACHE_LISTEN_PORT", value = "80" }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = "/ecs/ld-hijau-phpmyadmin"
          "awslogs-region"        = "ap-southeast-1"
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])
}

# CloudWatch Log Group for PHPMyAdmin
resource "aws_cloudwatch_log_group" "phpmyadmin_logs" {
  name              = "/ecs/ld-hijau-phpmyadmin"
  retention_in_days = 7
}

resource "aws_ecs_service" "this" {
  name            = "ld-hijau-phpmyadmin-service"
  cluster         = var.cluster_id
  launch_type     = "EC2"
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = 1

  deployment_minimum_healthy_percent = 50
  deployment_maximum_percent         = 200

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [var.security_group_id]
    assign_public_ip = false
  }

  service_registries {
    registry_arn = var.service_registry_arn
  }

  # load_balancer {
  #   target_group_arn = var.target_group_arn
  #   container_name   = "phpmyadmin"
  #   container_port   = 80
  # }

  # Placement constraints untuk PHPMyAdmin
  # placement_constraints {
  #   type       = "distinctInstance"
  #   expression = "attribute:ecs.availability-zone"
  # }

  depends_on = [aws_cloudwatch_log_group.phpmyadmin_logs]
}
