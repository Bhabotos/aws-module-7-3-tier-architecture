output "web_public_ip" {
  description = "Public IP of the Web EC2 instance."
  value       = aws_instance.web.public_ip
}

output "web_url" {
  description = "URL of the application (HTTP)."
  value       = "http://${aws_instance.web.public_ip}"
}

output "web_instance_id" {
  description = "Instance ID for Session Manager."
  value       = aws_instance.web.id
}

output "app_instance_id" {
  description = "Instance ID for Session Manager."
  value       = aws_instance.app.id
}

output "app_private_ip" {
  description = "Private IP of the App EC2 instance."
  value       = aws_instance.app.private_ip
}

output "rds_address" {
  description = "RDS hostname (private; not reachable from the internet)."
  value       = aws_db_instance.main.address
}

output "bundle_bucket" {
  description = "Dedicated S3 bucket holding the application bundles."
  value       = aws_s3_bucket.bundle.id
}
