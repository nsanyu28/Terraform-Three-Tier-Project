output "alb_dns_name" {
  description = "Open this in your browser (http://<value>)"
  value       = aws_lb.web.dns_name
}

output "internal_alb_dns_name" {
  description = "Internal ALB in front of the application tier"
  value       = aws_lb.app.dns_name
}

output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "app_subnet_ids" {
  value = aws_subnet.app[*].id
}

output "db_subnet_ids" {
  value = aws_subnet.db[*].id
}

output "rds_endpoint" {
  description = "MySQL endpoint (reachable only from the application tier)"
  value       = aws_db_instance.main.endpoint
}

output "rds_master_secret_arn" {
  description = "Secrets Manager secret that holds the generated DB master password"
  value       = aws_db_instance.main.master_user_secret[0].secret_arn
}
