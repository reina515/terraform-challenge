
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Bastion Host 
resource "aws_instance" "bastion" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public_1.id
  vpc_security_group_ids = [aws_security_group.bastion.id]
  key_name               = var.key_name

  tags = { Name = "Bastion-Host" }
}

# Web Tier Launch Template 
resource "aws_launch_template" "web" {
  name_prefix            = "Web-LT-"
  image_id               = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.web.id]
user_data = base64encode(file("${path.module}/userdata/web.sh"))
  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_ssm.name
  }

  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "Web-Server" }
  }
}

# Web Tier Auto Scaling Group 
resource "aws_autoscaling_group" "web" {
  name                = "Web-ASG"
  desired_capacity    = 2
  min_size            = 1
  max_size            = 4
  vpc_zone_identifier = [aws_subnet.public_1.id, aws_subnet.public_2.id]
  target_group_arns   = [aws_lb_target_group.web.arn]

  launch_template {
    id      = aws_launch_template.web.id
    version = "$Latest"
  }

  health_check_type         = "ELB"
  health_check_grace_period = 300

  tag {
    key                 = "Name"
    value               = "Web-Server"
    propagate_at_launch = true
  }
}

#Backend Tier Launch Template 
resource "aws_launch_template" "backend" {
  name_prefix            = "Backend-LT-"
  image_id               = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.backend.id]
  user_data              = base64encode(file("${path.module}/userdata/backend.sh"))

  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_ssm.name
  }

  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "Backend-Server" }
  }
}

# Backend Tier Auto Scaling Group 
resource "aws_autoscaling_group" "backend" {
  name                = "Backend-ASG"
  desired_capacity    = 2
  min_size            = 1
  max_size            = 3
  vpc_zone_identifier = [aws_subnet.private_1.id, aws_subnet.private_2.id]
  target_group_arns   = [aws_lb_target_group.backend.arn]

  launch_template {
    id      = aws_launch_template.backend.id
    version = "$Latest"
  }

  health_check_type         = "ELB"
  health_check_grace_period = 300

  tag {
    key                 = "Name"
    value               = "Backend-Server"
    propagate_at_launch = true
  }
}

# auto Scaling Policy for Web Tier 
resource "aws_autoscaling_policy" "web_scale_up" {
  name                   = "Web-Scale-Up"
  autoscaling_group_name = aws_autoscaling_group.web.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 70.0
  }
}

# auto Scaling Policy for Backend Tier 
resource "aws_autoscaling_policy" "backend_scale_up" {
  name                   = "Backend-Scale-Up"
  autoscaling_group_name = aws_autoscaling_group.backend.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 70.0
  }
}