output "alb_dns_name" {
  description = "DNS name of the public ALB (the only public entry point)."
  value       = aws_lb.public.dns_name
}

output "app_url" {
  description = "URL of the application (HTTP)."
  value       = "http://${aws_lb.public.dns_name}"
}

output "internal_alb_dns_name" {
  description = "DNS name of the internal ALB (resolves to private addresses only)."
  value       = aws_lb.internal.dns_name
}

output "target_group_names" {
  description = "Names of the two Target Groups."
  value = {
    web = aws_lb_target_group.web.name
    app = aws_lb_target_group.app.name
  }
}

output "web_instance_ids" {
  description = "Frontend instance IDs for Session Manager."
  value       = aws_instance.web[*].id
}

output "app_instance_ids" {
  description = "Backend instance IDs for Session Manager."
  value       = aws_instance.app[*].id
}

output "rds_address" {
  description = "RDS hostname (private; not reachable from the internet)."
  value       = aws_db_instance.main.address
}

output "bundle_bucket" {
  description = "Dedicated S3 bucket holding the application bundles."
  value       = aws_s3_bucket.bundle.id
}
