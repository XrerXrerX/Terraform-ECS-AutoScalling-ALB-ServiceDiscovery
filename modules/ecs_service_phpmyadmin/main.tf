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

# ─────────────────────────────────────────────────────────────
# ECS SERVICE AUTOSCALING FOR PHPMYADMIN
# ─────────────────────────────────────────────────────────────

# CloudWatch Alarm untuk CPU Utilization - Scale Up
resource "aws_cloudwatch_metric_alarm" "phpmyadmin_cpu_high" {
  alarm_name          = "${aws_ecs_service.this.name}-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = "300"
  statistic           = "Average"
  threshold           = "75"
  alarm_description   = "phpMyAdmin ECS CPU utilization high - scale up"
  alarm_actions       = [aws_appautoscaling_policy.phpmyadmin_cpu_policy.arn]

  dimensions = {
    ClusterName = var.cluster_id
    ServiceName = aws_ecs_service.this.name
  }
}

# CloudWatch Alarm untuk CPU Utilization - Scale Down
resource "aws_cloudwatch_metric_alarm" "phpmyadmin_cpu_low" {
  alarm_name          = "${aws_ecs_service.this.name}-cpu-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = "300"
  statistic           = "Average"
  threshold           = "55"
  alarm_description   = "phpMyAdmin ECS CPU utilization low - scale down"
  alarm_actions       = [aws_appautoscaling_policy.phpmyadmin_cpu_policy.arn]

  dimensions = {
    ClusterName = var.cluster_id
    ServiceName = aws_ecs_service.this.name
  }
}

# Application Auto Scaling Target
resource "aws_appautoscaling_target" "phpmyadmin_target" {
  max_capacity       = 5  # Max 5 tasks for cost control
  min_capacity       = 1  # Min 1 task for availability
  resource_id        = "service/${var.cluster_id}/${aws_ecs_service.this.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

# Application Auto Scaling Policy - Target Tracking
resource "aws_appautoscaling_policy" "phpmyadmin_cpu_policy" {
  name               = "${aws_ecs_service.this.name}-cpu-autoscaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.phpmyadmin_target.resource_id
  scalable_dimension = aws_appautoscaling_target.phpmyadmin_target.scalable_dimension
  service_namespace  = aws_appautoscaling_target.phpmyadmin_target.service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
    target_value       = 65.0  # Optimal target between 55% and 75%
    scale_in_cooldown  = 300   # 5 minutes - conservative
    scale_out_cooldown = 300   # 5 minutes - prevents flapping
  }
}
