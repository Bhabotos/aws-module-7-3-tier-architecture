data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

# Every Part A role is created with this permissions boundary. The boundary policy is
# created by an administrator, not by Terraform, so this user cannot widen it.
locals {
  role_permissions_boundary_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/${var.role_permissions_boundary_name}"
}

data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# ---------- Web tier role ----------

resource "aws_iam_role" "web" {
  name                 = "${var.name_prefix}-web-role"
  assume_role_policy   = data.aws_iam_policy_document.ec2_assume.json
  permissions_boundary = local.role_permissions_boundary_arn
}

resource "aws_iam_role_policy_attachment" "web_ssm" {
  role       = aws_iam_role.web.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "web_access" {
  statement {
    sid       = "ReadFrontendBundle"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.bundle.arn}/${aws_s3_object.frontend.key}"]
  }
}

resource "aws_iam_role_policy" "web_access" {
  name   = "frontend-bundle-read"
  role   = aws_iam_role.web.id
  policy = data.aws_iam_policy_document.web_access.json
}

resource "aws_iam_instance_profile" "web" {
  name = "${var.name_prefix}-web-profile"
  role = aws_iam_role.web.name
}

# ---------- App tier role ----------

resource "aws_iam_role" "app" {
  name                 = "${var.name_prefix}-app-role"
  assume_role_policy   = data.aws_iam_policy_document.ec2_assume.json
  permissions_boundary = local.role_permissions_boundary_arn
}

resource "aws_iam_role_policy_attachment" "app_ssm" {
  role       = aws_iam_role.app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "app_access" {
  statement {
    sid       = "ReadBackendBundle"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.bundle.arn}/${aws_s3_object.backend.key}"]
  }

  statement {
    sid       = "ReadRdsMasterSecret"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [aws_db_instance.main.master_user_secret[0].secret_arn]
  }
}

resource "aws_iam_role_policy" "app_access" {
  name   = "backend-bundle-and-db-secret-read"
  role   = aws_iam_role.app.id
  policy = data.aws_iam_policy_document.app_access.json
}

resource "aws_iam_instance_profile" "app" {
  name = "${var.name_prefix}-app-profile"
  role = aws_iam_role.app.name
}
