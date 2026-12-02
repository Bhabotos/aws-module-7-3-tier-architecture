# Screenshot checklist

Screenshots must come from my own AWS account (region `ap-south-1`) after the deployment. Part A files are saved under `screenshots/part-a/` and Part B files under `part-b-production/screenshots/part-b/`, with the file names below, then reference it in the README.

Before publishing, check every image for the 12-digit AWS account ID, access keys, session tokens, email addresses and secret values. Crop or blur anything sensitive.

## What the assignment requires, and which files cover it

The assignment lists nine kinds of evidence. Status of each: **Part A screenshots exist** (see the table below and the evidence index in `README.md`); **Part B screenshots exist** for all nine kinds of evidence, after the Part B deployment (see the Part B table below and the Part B Evidence Screenshots table in `README.md`).

| Required evidence | Part A file(s) | Part B file(s) |
|---|---|---|
| VPC | `a01` | `b01` |
| Subnets | `a02` | `b02` |
| Route tables | `a03` | `b03`, `b03a`–`b03e` |
| NAT Gateway | `a05` | `b04` |
| Security Groups | `a06` | `b05`, `b05a`–`b05e` |
| ALB | not part of Part A | `b06`, `b06a`, `b06b`, `b07`, `b07a` |
| Target Groups | not part of Part A | `b08`, `b08a`–`b08c`, `b09`, `b09a` |
| RDS | `a08` | `b10`, `b11` |
| Running application in the browser | `a09`, `a10` | `b12`, `b13` |

Extra proof that is not required but supports the written answers: Internet Gateway (`a04`), EC2 instances (`a07`; Part B `b14`, `b14a`, `b14b`, `b17`, `b18`), Session Manager (`a11`, not captured; Part B `b16`, `b16a`), Part B private subnet configuration (`b15`, `b15a`). A Part B private-access connectivity test has not been captured.

Rules for every screenshot: it must be a real capture of my own account (region `ap-south-1`), taken while the resources exist, with no editing other than cropping or blurring the account ID, email addresses and secrets. A screenshot that does not show what its row says does not count.

## Part A (`screenshots/part-a/`)

| File | What it must show | Done |
|---|---|---|
| `a01-vpc.png` | VPC list: the custom VPC `10.0.0.0/16` | [x] |
| `a02-subnets.png` | Four subnets: public, private app, two private DB, with CIDR and AZ | [x] |
| `a03-route-tables.png` | Public route table (0.0.0.0/0 to IGW) and private app route table (0.0.0.0/0 to NAT) | [x] |
| `a04-internet-gateway.png` | Internet Gateway attached to the VPC | [x] |
| `a05-nat-gateway.png` | NAT Gateway in the public subnet, state Available, with its Elastic IP | [x] |
| `a06-security-groups.png` | Inbound rules of web-sg (80), app-sg (3000 from web-sg), db-sg (3306 from app-sg) | [x] |
| `a07-ec2-instances.png` | Web instance with a public IP; App instance with no public IP | [x] |
| `a08-rds-details.png` | RDS instance: engine MySQL 8.4, **Publicly accessible: No**, private subnet group | [x] (the engine version is in `a08b-rds-engine-version.png`; `a08` and `a08b` together are the evidence) |
| `a09-app-browser.png` | The To-Do app open in a browser (URL visible), with a task added | [x] retaken; the URL bar is visible and the list shows one task (the capture does not show the moment it was added) |
| `a10-api-health.png` | `/api/health` response in the browser or terminal | [x] retaken; the URL bar shows the `/api/health` address |
| `a11-session-manager.png` | A Session Manager session on a private instance (proof no SSH is used) | [ ] |

Extra Part A captures that exist and are indexed in `README.md`: `a02b-vpc-resource-map.png`, `a03b-route-table-private-app.png`, `a06b-app-sg-inbound.png`, `a06c-db-sg-inbound.png`, `a08b-rds-engine-version.png`.

## Part B (`part-b-production/screenshots/part-b/`)

| File | What it shows | Done |
|---|---|---|
| `b01-vpc-details.png` | VPC `m7-partb-vpc`, state Available, IPv4 CIDR `10.1.0.0/16` | [x] |
| `b02-subnets.png` | Nine subnets of the VPC: public, private web and private app in `ap-south-1a` and `ap-south-1b`, plus three private DB subnets (the third in `ap-south-1c`) | [x] |
| `b03-route-tables.png` | The five route tables of the VPC (public, private-1, private-2, private-db, main) with their subnet association counts | [x] |
| `b03a-rt-subnet-associations.png` | Subnet list with the route table of each subnet | [x] |
| `b03b-rt-public-routes.png` | Public route table: `0.0.0.0/0` to the Internet Gateway, plus the local route | [x] |
| `b03c-rt-private-1-routes.png` | Private route table 1: `0.0.0.0/0` to the NAT Gateway, a prefix-list route to a VPC endpoint, plus the local route | [x] |
| `b03d-rt-private-2-routes.png` | Private route table 2: same routes as private route table 1 | [x] |
| `b03e-rt-private-db-routes.png` | Private DB route table: local route only | [x] |
| `b04-nat-gateway.png` | NAT Gateway `m7-partb-nat-1`, state Available, in `m7-partb-public-1` | [x] |
| `b05-security-groups.png` | The Security Groups of the VPC: alb-public, alb-internal, web, app, db (and the default group) | [x] (the list does not show rules; inbound rules are in `b05a`–`b05e`) |
| `b05a-sg-alb-public-inbound.png` | `alb-public-sg` inbound: HTTP 80 from `0.0.0.0/0` | [x] |
| `b05b-sg-alb-internal-inbound.png` | `alb-internal-sg` inbound: HTTP 80 from the web Security Group | [x] |
| `b05c-sg-web-inbound.png` | `web-sg` inbound: HTTP 80 from the public ALB Security Group | [x] |
| `b05d-sg-app-inbound.png` | `app-sg` inbound: TCP 3000 from the internal ALB Security Group | [x] |
| `b05e-sg-db-inbound.png` | `db-sg` inbound: MySQL 3306 from the app Security Group | [x] |
| `b06-alb-details.png` | Public ALB `m7-partb-public-alb`: Active, Internet-facing, two AZs | [x] |
| `b06a-load-balancers-list.png` | Both load balancers: `m7-partb-public-alb` (Internet-facing) and `m7-partb-internal-alb` (Internal), both Active | [x] |
| `b06b-internal-alb-details.png` | Internal ALB `m7-partb-internal-alb`: Active, scheme Internal, two AZs | [x] |
| `b07-alb-listeners.png` | Public ALB listener HTTP 80 forwarding to `m7-partb-web-tg` | [x] |
| `b07a-internal-alb-listeners.png` | Internal ALB listener HTTP 80 forwarding to `m7-partb-app-tg` | [x] |
| `b08-target-group.png` | `m7-partb-app-tg`: HTTP 3000, internal ALB, 2 targets, 2 healthy | [x] |
| `b08a-target-groups-list.png` | Both Target Groups: `app-tg` (3000, internal ALB) and `web-tg` (80, public ALB) | [x] |
| `b08b-app-tg-health-check-settings.png` | `app-tg` health check: HTTP, path `/api/health`, success code 200 | [x] |
| `b08c-web-tg-health-check-settings.png` | `web-tg` health check: HTTP, path `/healthz`, success code 200 | [x] |
| `b09-target-health.png` | `app-tg` registered targets: `m7-partb-app-1` and `m7-partb-app-2` **Healthy**, in two AZs | [x] |
| `b09a-web-tg-target-health.png` | `web-tg` registered targets: `m7-partb-web-1` and `m7-partb-web-2` **Healthy**, in two AZs | [x] |
| `b10-rds-details.png` | RDS `m7-partb-mysql`: Available, MySQL Community, `db.t4g.micro`, `ap-south-1a` | [x] (Multi-AZ is not visible in the capture) |
| `b11-rds-connectivity.png` | RDS connectivity: Publicly accessible **No**, subnet group `m7-partb-db-subnets`, port 3306, `db-sg` | [x] |
| `b12-app-browser.png` | The To-Do app loaded in a browser | [x] (the URL bar is not visible, so the ALB DNS name is not shown, and the list is empty, so no task is shown) |
| `b13-app-health.png` | Health response `{"status":"ok","database":"connected"}` in the browser | [x] (the URL bar is not visible) |
| `b14-ec2-instances.png` | Four instances (web-1, app-1, web-2, app-2) running, 3/3 checks passed, across `ap-south-1a` and `ap-south-1b` | [x] (the public IPv4 column is not visible) |
| `b14a-ec2-app-1-details.png` | `m7-partb-app-1`: no public IPv4 address, private subnet, IMDSv2 required | [x] |
| `b14b-ec2-app-2-details.png` | `m7-partb-app-2`: no public IPv4 address, private subnet, IMDSv2 required | [x] |
| `b15-private-access-check.png` | Subnet `m7-partb-private-app-1` (`10.1.21.0/24`, `ap-south-1a`): Auto-assign public IPv4 address **No**, route table `m7-partb-rt-private-1` | [x] as subnet configuration only (despite the file name, it is not a connectivity test; see below) |
| `b15a-private-app-subnet-routes.png` | Route table of `m7-partb-private-app-1`: local route, `0.0.0.0/0` to the NAT Gateway, S3 prefix list to a VPC endpoint; no Internet Gateway route | [x] |
| `b16-session-manager-session.png` | Session Manager shell on `m7-partb-app-1` as `ssm-user`, showing its private IP `10.1.21.249` (from instance metadata) | [x] |
| `b16a-ssm-agent-status-app-1.png` | Connect page of `m7-partb-app-1`: SSM Agent ping status **Online**, Session Manager connection status **Connected**, IAM role `m7-partb-app-role` | [x] |
| `b17-web-instance-1-details.png` | `m7-partb-web-1`: Running, no public IPv4 address, no public DNS, no Elastic IP, private IPv4 `10.1.11.228` | [x] |
| `b18-web-instance-2-details.png` | `m7-partb-web-2`: Running, no public IPv4 address, no public DNS, no Elastic IP, private IPv4 `10.1.12.206` | [x] |

Not captured yet for Part B:
- terminal output of the end-to-end curl tests through the ALB, or a browser capture with the ALB DNS name in the URL bar
- the browser add/tick/delete test
- a private-access connectivity test: proof that a connection from the internet to the private servers or to the RDS endpoint on port 3306 fails (`b11`, `b14a`, `b14b`, `b15`, `b15a`, `b17` and `b18` show the configuration that should prevent it, not a test)
- saved output of the local health checks on the backend instances
- RDS Multi-AZ shown in the Console
- console output from after the permissions-boundary fix, showing the initializer and follower finishing

Account ID note:
- **Redacted:** `b15-private-access-check.png`, `b15a-private-app-subnet-routes.png`, `b16-session-manager-session.png`, `b16a-ssm-agent-status-app-1.png`, `b17-web-instance-1-details.png` and `b18-web-instance-2-details.png`. The account ID in the console header is covered in `b15`, `b15a`, `b16a`, `b17` and `b18`; the subnet ARN is covered in `b15`, and a partly hidden field under the banner in `b15a`; the Compute Optimizer error box with the IAM user ARN is covered in `b17` and `b18`; the Session Manager session ID is covered in `b16`. The evidence each row above describes is still visible.
- **Not redacted:** the other 33 Part B screenshots (`b01` to `b14b`) still show the 12-digit AWS account ID in the console header and in some ARNs and Owner fields. They are already pushed, so the rule above is not met for them.
- The account name and the IAM user name in the console header are still visible in the redacted console screenshots.

## Cleanup evidence (optional but useful)

| File | What it must show | Done |
|---|---|---|
| `cleanup-no-billable-resources.png` | The four listing commands from the README returning empty after `terraform destroy` | [ ] |
