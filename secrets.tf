#SSM Parameters
resource "aws_ssm_parameter" "db_password" {
  name  = "/twotier/database/password"
  type  = "SecureString"
  value = var.db_password

  tags = { Name = "DB-Password" }
}

resource "aws_ssm_parameter" "app_config" {
  name  = "/twotier/app/config"
  type  = "String"
  value = "production"

  tags = { Name = "App-Config" }
}

#IAM Role for EC2 to access SSM
resource "aws_iam_role" "ec2_ssm" {
  name = "EC2-SSM-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })

  tags = { Name = "EC2-SSM-Role" }
}

# Attach SSM Policy
resource "aws_iam_role_policy_attachment" "ec2_ssm" {
  role       = aws_iam_role.ec2_ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Instance Profile
resource "aws_iam_instance_profile" "ec2_ssm" {
  name = "EC2-SSM-Profile"
  role = aws_iam_role.ec2_ssm.name
}