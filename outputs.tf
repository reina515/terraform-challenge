output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "alb_dns_name" {
  description = "DNS name of the External ALB"
  value       = aws_lb.external.dns_name
}

output "internal_alb_dns" {
  description = "DNS name of the Internal ALB for backend"
  value       = aws_lb.internal.dns_name
}

output "bastion_public_ip" {
  description = "Public IP of the bastion host"
  value       = aws_instance.bastion.public_ip
}

output "db_password_ssm_path" {
  description = "SSM path for the database password"
  value       = aws_ssm_parameter.db_password.name
}