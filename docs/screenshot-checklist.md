# Screenshot checklist

Screenshots must come from my own AWS account (region `ap-south-1`) after the deployment. Save each one under `screenshots/part-a/` or `screenshots/part-b/` with the file name below, then reference it in the README.

Before publishing, check every image for the 12-digit AWS account ID, access keys, session tokens, email addresses and secret values. Crop or blur anything sensitive.

## What the assignment requires, and which files cover it

The assignment lists nine kinds of evidence. Status of each: **Part A screenshots exist** (see the table below and the evidence index in `README.md`); **no Part B screenshot has been taken**, because Part B is not deployed.

| Required evidence | Part A file(s) | Part B file(s) |
|---|---|---|
| VPC | `a01` | `b01` |
| Subnets | `a02` | `b02` |
| Route tables | `a03` | `b03` |
| NAT Gateway | `a05` | `b04` |
| Security Groups | `a06` | `b05` |
| ALB | not part of Part A | `b06`, `b09` |
| Target Groups | not part of Part A | `b07`, `b08` |
| RDS | `a08` | `b11` |
| Running application in the browser | `a09`, `a10` | `b12`, `b13` |

Extra proof that is not required but supports the written answers: Internet Gateway (`a04`), EC2 instances (`a07`, `b10`), Session Manager (`a11`, `b15`), private-access test (`b14`).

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

## Part B (`screenshots/part-b/`)

| File | What it must show | Done |
|---|---|---|
| `b01-vpc.png` | VPC `10.1.0.0/16` | [ ] |
| `b02-subnets.png` | Eight subnets across two AZs (public, private web, private app, private DB) | [ ] |
| `b03-route-tables.png` | Public, private (NAT) and database (local only) route tables | [ ] |
| `b04-nat-gateway.png` | NAT Gateway, state Available | [ ] |
| `b05-security-groups.png` | alb-public, web, alb-internal, app, db Security Groups with their inbound rules | [ ] |
| `b06-public-alb.png` | Public ALB: scheme internet-facing, two AZs, listener HTTP 80 | [ ] |
| `b07-web-target-group.png` | `web-tg` with both targets **healthy** and the health check settings | [ ] |
| `b08-app-target-group.png` | `app-tg` with both targets **healthy** | [ ] |
| `b09-internal-alb.png` | Internal ALB: scheme **internal** | [ ] |
| `b10-ec2-private.png` | Four instances, none with a public IPv4 address, across two AZs | [ ] |
| `b11-rds-multi-az.png` | RDS: Multi-AZ yes, Publicly accessible: No | [ ] |
| `b12-app-via-alb.png` | The app in a browser using the ALB DNS name, with a task added | [ ] |
| `b13-end-to-end-test.png` | Terminal output of the curl tests through the ALB (health, tasks) | [ ] |
| `b14-private-check.png` | Proof the database/private servers are not reachable from the internet | [ ] |
| `b15-session-manager.png` | Session Manager session on a private instance | [ ] |

## Cleanup evidence (optional but useful)

| File | What it must show | Done |
|---|---|---|
| `cleanup-no-billable-resources.png` | The four listing commands from the README returning empty after `terraform destroy` | [ ] |
