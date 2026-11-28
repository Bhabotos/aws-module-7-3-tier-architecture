variable "region" {
  description = "AWS Region for all resources."
  type        = string
  default     = "ap-south-1"
}

variable "aws_profile" {
  description = "AWS CLI profile with temporary credentials."
  type        = string
  default     = "devops"
}

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
  default     = "m7-parta"
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Public subnet (Web tier, NAT Gateway)."
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_app_subnet_cidr" {
  description = "Private subnet for the App tier."
  type        = string
  default     = "10.0.2.0/24"
}

variable "private_db_subnet_cidrs" {
  description = "Two private subnets in two AZs (RDS subnet groups need at least two AZs)."
  type        = list(string)
  default     = ["10.0.3.0/24", "10.0.4.0/24"]
}

variable "instance_type" {
  description = "EC2 instance type for the Web and App tiers."
  type        = string
  default     = "t3.micro"
}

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

variable "db_backup_retention_days" {
  description = "Automated RDS backup retention. 0 disables backups (lab default; also avoids free-tier limits). Use 7 or more for real data."
  type        = number
  default     = 0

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

variable "bundle_bucket_force_destroy" {
  description = "true = destroy also deletes the bundle bucket's objects. Safe here: it only holds two re-buildable zips."
  type        = bool
  default     = true
}

variable "db_user_host_pattern" {
  description = <<-EOT
    MySQL host pattern for the application user. "%" is used because the network
    restriction is enforced by the DB Security Group (MySQL 3306 only from the App
    Security Group) and RDS may match clients by name instead of IP.
  EOT
  type        = string
  default     = "%"

  validation {
    condition     = can(regex("^[0-9A-Za-z.%_-]+$", var.db_user_host_pattern))
    error_message = "db_user_host_pattern may only contain letters, digits and . % _ -"
  }
}

variable "node_version" {
  description = "Node.js 22 LTS release installed on the App tier (official tarball from nodejs.org)."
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

variable "role_permissions_boundary_name" {
  description = "Name of the customer-managed IAM policy used as the permissions boundary of every Part A role (created by an administrator)."
  type        = string
  default     = "m7-parta-role-boundary"
}
