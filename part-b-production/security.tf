# Traffic chain:
#   internet -> alb_public (80) -> web (80) -> alb_internal (80) -> app (3000) -> db (3306)
# No SSH rule anywhere; administration uses AWS Systems Manager Session Manager.
# Security Group rules are stateful, so replies need no extra rules. Traffic to the AWS
# DNS resolver, instance metadata and time service is not filtered by Security Groups.

resource "aws_security_group" "alb_public" {
  name        = "${var.name_prefix}-alb-public-sg"
  description = "Public ALB: HTTP from the internet"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${var.name_prefix}-alb-public-sg" }
}

resource "aws_security_group" "web" {
  name        = "${var.name_prefix}-web-sg"
  description = "Frontend tier: HTTP from the public ALB only"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${var.name_prefix}-web-sg" }
}

resource "aws_security_group" "alb_internal" {
  name        = "${var.name_prefix}-alb-internal-sg"
  description = "Internal ALB: HTTP from the frontend tier only"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${var.name_prefix}-alb-internal-sg" }
}

resource "aws_security_group" "app" {
  name        = "${var.name_prefix}-app-sg"
  description = "Backend tier: port 3000 from the internal ALB only"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${var.name_prefix}-app-sg" }
}

resource "aws_security_group" "db" {
  name        = "${var.name_prefix}-db-sg"
  description = "Database tier: MySQL from the backend tier only"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${var.name_prefix}-db-sg" }
}

# ---------- inbound ----------

resource "aws_vpc_security_group_ingress_rule" "alb_public_http" {
  security_group_id = aws_security_group.alb_public.id
  description       = "HTTP from the internet"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "web_from_alb" {
  security_group_id            = aws_security_group.web.id
  description                  = "HTTP from the public ALB"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.alb_public.id
}

resource "aws_vpc_security_group_ingress_rule" "alb_internal_from_web" {
  security_group_id            = aws_security_group.alb_internal.id
  description                  = "HTTP from the frontend tier"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.web.id
}

resource "aws_vpc_security_group_ingress_rule" "app_from_alb_internal" {
  security_group_id            = aws_security_group.app.id
  description                  = "Node API from the internal ALB"
  ip_protocol                  = "tcp"
  from_port                    = 3000
  to_port                      = 3000
  referenced_security_group_id = aws_security_group.alb_internal.id
}

resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  security_group_id            = aws_security_group.db.id
  description                  = "MySQL from the backend tier"
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
  referenced_security_group_id = aws_security_group.app.id
}

# ---------- outbound (restricted; the database tier has none) ----------

resource "aws_vpc_security_group_egress_rule" "alb_public_to_web" {
  security_group_id            = aws_security_group.alb_public.id
  description                  = "Forward to the frontend tier"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.web.id
}

resource "aws_vpc_security_group_egress_rule" "alb_internal_to_app" {
  security_group_id            = aws_security_group.alb_internal.id
  description                  = "Forward to the backend tier"
  ip_protocol                  = "tcp"
  from_port                    = 3000
  to_port                      = 3000
  referenced_security_group_id = aws_security_group.app.id
}

# Web and App reach the internet only through the NAT Gateway (no inbound path exists).
resource "aws_vpc_security_group_egress_rule" "web_http" {
  security_group_id = aws_security_group.web.id
  description       = "HTTP: OS packages, and the internal ALB"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "web_https" {
  security_group_id = aws_security_group.web.id
  description       = "HTTPS: installers, S3, Systems Manager"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "app_http" {
  security_group_id = aws_security_group.app.id
  description       = "HTTP: OS packages"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "app_https" {
  security_group_id = aws_security_group.app.id
  description       = "HTTPS: installers, S3, Secrets Manager, Systems Manager"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "app_to_db" {
  security_group_id            = aws_security_group.app.id
  description                  = "MySQL to the database tier"
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
  referenced_security_group_id = aws_security_group.db.id
}
