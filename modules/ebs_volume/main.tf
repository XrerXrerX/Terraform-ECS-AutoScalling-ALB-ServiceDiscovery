resource "aws_ebs_volume" "this" {
  availability_zone = var.az
  size              = var.volume_size
  type              = "gp3"

  tags = merge(var.tags, {
    Name = "yourproject-ebs"
  })
}
