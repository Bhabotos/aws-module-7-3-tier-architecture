variable "region" {
  description = "AWS Region for all resources."
  type        = string
  default     = "ap-south-1"
}

variable "aws_profile" {
  description = "AWS CLI profile with temporary credentials (set to empty to use environment credentials)."
  type        = string
  default     = "devops"
}

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
  default     = "m7-partb"
}

# ---------- network ----------

variable "vpc_cidr" {
  description = "CIDR block of the VPC (different from Part A so both can exist side by side)."
  type        = string
  default     = "10.1.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Public subnets, one per AZ (ALB and NAT Gateway only)."
  type        = list(string)
  default     = ["10.1.1.0/24", "10.1.2.0/24"]
}

variable "private_web_subnet_cidrs" {
  description = "Private subnets for the frontend (Nginx) tier, one per AZ."
  type        = list(string)
  default     = ["10.1.11.0/24", "10.1.12.0/24"]
}

variable "private_app_subnet_cidrs" {
  description = "Private subnets for the backend (Node.js) tier and the internal ALB, one per AZ."
  type        = list(string)
  default     = ["10.1.21.0/24", "10.1.22.0/24"]
}

variable "private_db_subnet_cidrs" {
  description = "Private subnets for RDS, one per AZ."
  type        = list(string)
  default     = ["10.1.31.0/24", "10.1.32.0/24"]
}

variable "nat_gateway_per_az" {
  description = <<-EOT
    false = one NAT Gateway (cheaper; outbound internet for the private tiers depends on one AZ).
    true  = one NAT Gateway per AZ (no single AZ dependency for outbound traffic; costs more).
  EOT
  type        = bool
  default     = false
}

# ---------- compute ----------

variable "instance_type" {
  description = "EC2 instance type for the frontend and backend tiers."
  type        = string
  default     = "t3.micro"
}

variable "node_version" {
  description = "Node.js 22 LTS release installed on the backend tier (official tarball from nodejs.org)."
  type        = string
  default     = "22.23.5"
}

variable "node_sha256" {
  description = "SHA-256 of node-v<node_version>-linux-x64.tar.gz, copied from the official SHASUMS256.txt."
  type        = string
  default     = "c54118104acc524633b5abe106bbf44a53126ec8b4e5fa105cb92b5d7de8a1a1"

  validation {
    condition     = can(regex("^[0-9a-f]{64}$", var.node_sha256))
    error_message = "node_sha256 must be 64 lowercase hex characters."
  }
}

variable "aws_cli_key_fingerprint" {
  description = "Fingerprint of the AWS CLI Team public key, as published in the AWS CLI install documentation."
  type        = string
  default     = "FB5DB77FD5C118B80511ADA8A6310ACC4672475C"
}

variable "bundle_dir" {
  description = "Folder holding backend-bundle.zip and frontend-bundle.zip (built by scripts/build-bundles.ps1)."
  type        = string
  default     = "../app-bundle"
}

variable "bundle_bucket_force_destroy" {
  description = "true = destroy also deletes the bundle bucket's objects. Safe here: it only holds two re-buildable zips."
  type        = bool
  default     = true
}

# ---------- database ----------

variable "db_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "db_engine_version" {
  description = "RDS MySQL engine version (same major version as Module 4)."
  type        = string
  default     = "8.4"
}

variable "db_allocated_storage" {
  description = "RDS storage in GB."
  type        = number
  default     = 20
}

variable "db_multi_az" {
  description = "true = standby database in the second AZ with automatic failover (about double the instance and storage cost)."
  type        = bool
  default     = true
}

variable "db_backup_retention_days" {
  description = "Automated RDS backup retention in days. Set 0 if the account does not allow backups (some free-tier accounts)."
  type        = number
  default     = 1

  validation {
    condition     = var.db_backup_retention_days >= 0 && var.db_backup_retention_days <= 35
    error_message = "db_backup_retention_days must be between 0 and 35."
  }
}

variable "db_skip_final_snapshot" {
  description = "true = no final snapshot on destroy (lab default, clean teardown). Set false to keep a final snapshot."
  type        = bool
  default     = true
}

variable "db_deletion_protection" {
  description = "false = terraform destroy can delete the database (lab default). Set true for real data."
  type        = bool
  default     = false
}

variable "db_user_host_pattern" {
  description = <<-EOT
    MySQL host pattern for the application user. "%" is used because the network
    restriction is enforced by the DB Security Group (3306 only from the App Security Group).
  EOT
  type        = string
  default     = "%"

  validation {
    condition     = can(regex("^[0-9A-Za-z.%_-]+$", var.db_user_host_pattern))
    error_message = "db_user_host_pattern may only contain letters, digits and . % _ -"
  }
}

# ---------- load balancers ----------

variable "alb_deletion_protection" {
  description = "false = terraform destroy can delete the load balancers (lab default). Set true for real workloads."
  type        = bool
  default     = false
}
