# Shared credential of the application's MySQL user.
#
# Both backend instances must use the SAME password, so it lives in one secret. Terraform
# creates only the empty secret; the "initializer" backend instance generates the password
# on the instance and stores it with put-secret-value. The value never passes through
# Terraform, its state, user data or logs.
resource "aws_secretsmanager_secret" "app_db" {
  name_prefix = "${var.name_prefix}-app-db-"
  description = "Application MySQL user credential (username and password as JSON)"

  # Lab setting: delete immediately on destroy so a re-deploy does not collide with a
  # secret that is scheduled for deletion.
  recovery_window_in_days = 0

  tags = { Name = "${var.name_prefix}-app-db-secret" }
}
