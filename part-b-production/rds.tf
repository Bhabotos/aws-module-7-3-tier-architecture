resource "aws_db_subnet_group" "main" {
  name       = "${var.name_prefix}-db-subnets"
  subnet_ids = aws_subnet.private_db[*].id

  tags = { Name = "${var.name_prefix}-db-subnets" }
}

# db_name is intentionally not set: schema.sql from Module 4 creates the
# "todo_app" database itself with the utf8mb4_unicode_ci collation.
resource "aws_db_instance" "main" {
  identifier = "${var.name_prefix}-mysql"

  engine         = "mysql"
  engine_version = var.db_engine_version
  instance_class = var.db_instance_class

  allocated_storage = var.db_allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  # RDS generates the master password and stores it in AWS Secrets Manager.
  # It never appears in Terraform code or variables.
  username                    = "admin"
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false

  # Standby copy in the second AZ with automatic failover.
  multi_az = var.db_multi_az

  # Lab defaults give a clean teardown; see the db_* variables to harden for real data.
  backup_retention_period   = var.db_backup_retention_days
  skip_final_snapshot       = var.db_skip_final_snapshot
  final_snapshot_identifier = var.db_skip_final_snapshot ? null : "${var.name_prefix}-final-snapshot"
  deletion_protection       = var.db_deletion_protection
  apply_immediately         = true

  tags = { Name = "${var.name_prefix}-mysql" }
}
