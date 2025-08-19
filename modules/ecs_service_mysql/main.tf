resource "aws_ecs_task_definition" "this" {
  family                   = "ld-hijau-mysql"
  requires_compatibilities = ["EC2"]
  network_mode             = "awsvpc"
  execution_role_arn       = var.execution_role_arn
  task_role_arn           = var.task_role_arn

  volume {
    name      = "mysql_data"
    host_path = "/mnt/ebs/mysql"
  }

  container_definitions = jsonencode([
    {
      name      = "mysql"
      image     = var.image
      memory    = 512
      cpu       = 256
      essential = true

      mountPoints = [
        {
          sourceVolume  = "mysql_data"
          containerPath = "/var/lib/mysql"
        }
      ]

      environment = [
        { name = "MYSQL_DATABASE",      value = var.db_name },
        { name = "MYSQL_USER",          value = var.db_user },
        { name = "MYSQL_PASSWORD",      value = var.db_password },
        { name = "MYSQL_ROOT_PASSWORD", value = var.db_root_password }
      ]

      portMappings = [
        { containerPort = 3306 }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = "/ecs/ld-hijau-mysql"
          "awslogs-region"        = "ap-southeast-1"
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])
}

# CloudWatch Log Group for MySQL
resource "aws_cloudwatch_log_group" "mysql_logs" {
  name              = "/ecs/ld-hijau-mysql"
  retention_in_days = 7
}

resource "aws_ecs_service" "this" {
  name            = "ld-hijau-mysql-service"
  cluster         = var.cluster_id
  launch_type     = "EC2"
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = 1

  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [var.security_group_id]
    assign_public_ip = false
  }

  service_registries {
    registry_arn = var.service_registry_arn
  }

  depends_on = [aws_cloudwatch_log_group.mysql_logs]

    # Placement constraints untuk MySQL
  # placement_constraints {
  #   type       = "distinctInstance"
  #   expression = "attribute:ecs.availability-zone"
  # }
}

# ─────────────────────────────────────────────────────────────
# MYSQL SERVICE AUTOSCALING (OPTIONAL - NOT RECOMMENDED)
# ─────────────────────────────────────────────────────────────

# ⚠️ PERHATIAN: MySQL autoscaling TIDAK direkomendasikan karena:
# 1. Data consistency issues
# 2. Connection pooling problems  
# 3. Database locking conflicts
# 4. Performance degradation

# Jika tetap ingin diimplementasikan, uncomment kode di bawah:

# # CloudWatch Alarm untuk MySQL CPU
# resource "aws_cloudwatch_metric_alarm" "mysql_cpu_high" {
#   alarm_name          = "${aws_ecs_service.this.name}-cpu-high"
#   comparison_operator = "GreaterThanThreshold"
#   evaluation_periods  = "3"
#   metric_name         = "CPUUtilization"
#   namespace           = "AWS/ECS"
#   period              = "120"
#   statistic           = "Average"
#   threshold           = "80"
#   alarm_description   = "MySQL CPU utilization high"
#   alarm_actions       = [aws_appautoscaling_policy.mysql_cpu_policy.arn]

#   dimensions = {
#     ClusterName = var.cluster_id
#     ServiceName = aws_ecs_service.this.name
#   }
# }

# # Application Auto Scaling Target untuk MySQL
# resource "aws_appautoscaling_target" "mysql_target" {
#   max_capacity       = 2  # Max 2 MySQL instances
#   min_capacity       = 1  # Min 1 MySQL instance
#   resource_id        = "service/${var.cluster_id}/${aws_ecs_service.this.name}"
#   scalable_dimension = "ecs:service:DesiredCount"
#   service_namespace  = "ecs"
# }

# # Application Auto Scaling Policy untuk MySQL
# resource "aws_appautoscaling_policy" "mysql_cpu_policy" {
#   name               = "${aws_ecs_service.this.name}-cpu-autoscaling"
#   policy_type        = "TargetTrackingScaling"
#   resource_id        = aws_appautoscaling_target.mysql_target.resource_id
#   scalable_dimension = aws_appautoscaling_target.mysql_target.scalable_dimension
#   service_namespace  = aws_appautoscaling_target.mysql_target.service_namespace

#   target_tracking_scaling_policy_configuration {
#     predefined_metric_specification {
#       predefined_metric_type = "ECSServiceAverageCPUUtilization"
#     }
#     target_value = 80.0
#     scale_in_cooldown  = 600  # 10 menit
#     scale_out_cooldown = 600  # 10 menit
#   }
# }
