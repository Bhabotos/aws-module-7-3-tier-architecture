# Signature-verified AWS CLI installer snippet, shared by both tiers' user data.
locals {
  install_aws_cli = templatefile("${path.module}/user-data/install-aws-cli.sh.tftpl", {
    pubkey      = trimspace(file("${path.module}/user-data/aws-cli-public-key.asc"))
    fingerprint = var.aws_cli_key_fingerprint
  })

  # The VPC DNS resolver is always the VPC base address plus two.
  vpc_resolver_ip = cidrhost(var.vpc_cidr, 2)
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ---------- backend tier: one instance per AZ, private subnets, no public IP ----------

resource "aws_instance" "app" {
  count = 2

  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private_app[count.index].id
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.app.name
  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required" # IMDSv2 only
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  user_data = templatefile("${path.module}/user-data/app.sh.tftpl", {
    region          = var.region
    bucket          = aws_s3_bucket.bundle.id
    backend_key     = aws_s3_object.backend.key
    node_version    = var.node_version
    node_sha256     = var.node_sha256
    install_aws_cli = local.install_aws_cli
    init_script = templatefile("${path.module}/user-data/todo-init-db.sh.tftpl", {
      region            = var.region
      db_host           = aws_db_instance.main.address
      master_secret_arn = aws_db_instance.main.master_user_secret[0].secret_arn
      app_secret_arn    = aws_secretsmanager_secret.app_db.arn
      app_host_pattern  = var.db_user_host_pattern
      # Only the first instance creates the MySQL user; the second waits for the shared secret.
      init_role = count.index == 0 ? "initializer" : "follower"
    })
  })
  user_data_replace_on_change = true

  tags = { Name = "${var.name_prefix}-app-${count.index + 1}" }

  # NAT routes and IAM policies must exist before the instance boots.
  depends_on = [
    aws_route_table_association.private_app,
    aws_nat_gateway.main,
    aws_s3_object.backend,
    aws_iam_role_policy.app_access,
    aws_iam_role_policy_attachment.app_ssm,
  ]
}

# ---------- frontend tier: one instance per AZ, private subnets, no public IP ----------

resource "aws_instance" "web" {
  count = 2

  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.private_web[count.index].id
  vpc_security_group_ids      = [aws_security_group.web.id]
  iam_instance_profile        = aws_iam_instance_profile.web.name
  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required" # IMDSv2 only
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  user_data = templatefile("${path.module}/user-data/web.sh.tftpl", {
    region           = var.region
    bucket           = aws_s3_bucket.bundle.id
    frontend_key     = aws_s3_object.frontend.key
    internal_alb_dns = aws_lb.internal.dns_name
    resolver_ip      = local.vpc_resolver_ip
    install_aws_cli  = local.install_aws_cli
  })
  user_data_replace_on_change = true

  tags = { Name = "${var.name_prefix}-web-${count.index + 1}" }

  depends_on = [
    aws_route_table_association.private_web,
    aws_nat_gateway.main,
    aws_s3_object.frontend,
    aws_iam_role_policy.web_access,
    aws_iam_role_policy_attachment.web_ssm,
  ]
}
