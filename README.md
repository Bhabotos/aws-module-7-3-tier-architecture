# AWS 3-Tier Architecture: From Basic to Production-Ready

Module 7 assignment. The application is the Module 4 To-Do app (Nginx frontend, Node.js/Express backend, MySQL database). It is built with Terraform for two designs. **Part A and Part B have both been deployed on AWS.**

- **Part A**: a basic design. The frontend is in a public subnet, the backend and database are in private subnets.
- **Part B**: a production-style design. A load balancer is the only public entry point, and the frontend, backend and database are all in private subnets across two Availability Zones.

> **Status:** Terraform for both parts is written and validated. **Part A is deployed** in `ap-south-1` (42 resources created with Terraform), and its evidence screenshots are stored in `screenshots/part-a/` and shown in [Evidence Screenshots](#evidence-screenshots). **Part B has been deployed** in `ap-south-1`, and its evidence screenshots are stored in `part-b-production/screenshots/part-b/` and shown in [Part B Evidence Screenshots](#part-b-production-ready-3-tier-architecture-1). Some Part B evidence is still pending: the recorded end-to-end test outputs through the ALB (section 15) and a connectivity test showing that the private servers and RDS (port 3306) cannot be reached from the internet have not been captured. No result is claimed before it has been observed.

## Contents

1. [Repository layout](#repository-layout)
2. [Architecture diagrams](#architecture-diagrams)
3. [Part A: Basic 3-tier architecture](#part-a-basic-3-tier-architecture)
4. [Part B: Production-ready 3-tier architecture](#part-b-production-ready-3-tier-architecture)
5. [Part C: Comparison and reflection](#part-c-comparison-and-reflection)
6. [Proof of work (screenshots)](#proof-of-work-screenshots)
7. [Deploy, test and clean up](#deploy-test-and-clean-up)
8. [Cost notes](#cost-notes)
9. [Security notes and known limitations](#security-notes-and-known-limitations)
10. [Troubleshooting](#troubleshooting)

## Repository layout

```
part-a-basic/         Terraform for Part A (its own state)
part-b-production/    Terraform for Part B (its own state)
scripts/              build-bundles.ps1 (builds the two application bundles)
diagrams/             architecture diagrams (SVG and PNG)
screenshots/          Part A AWS Console and browser evidence (part-a/)
part-b-production/screenshots/part-b/   Part B AWS Console and browser evidence
docs/                 screenshot checklist
```

The Module 4 source repository is private, so its code is not copied here. `scripts/build-bundles.ps1` builds two small zip files from an explicit list of eight files (backend: `server.js`, `db.js`, `package.json`, `package-lock.json`, `schema.sql`; frontend: `index.html`, `style.css`, `app.js`). It never reads the local `.env` file and never includes `node_modules`. The zips are git-ignored.

## Architecture diagrams

Part A: public frontend, private backend and database.

![Part A architecture](diagrams/part-a-basic-architecture.png)

Part B: public load balancer, everything else private, two Availability Zones.

![Part B architecture](diagrams/part-b-production-architecture.png)

(Editable SVG versions: [Part A](diagrams/part-a-basic-architecture.svg), [Part B](diagrams/part-b-production-architecture.svg).)

---

## Part A: Basic 3-tier architecture

### 1. What a VPC is and why a custom VPC is needed

A VPC (Virtual Private Cloud) is my own isolated virtual network inside AWS. I choose its IP range, subnets, routes and firewall rules, so nothing in it is reachable unless I allow it. The default VPC that AWS creates is open and shared by every lab, with public subnets only. A three-tier application needs a place where only the web tier is exposed and the application and database tiers are not, so the network has to be designed for it. Part A uses a custom VPC, `10.0.0.0/16`.

### 2. Public and private subnets, and which tier goes where

A subnet is a slice of the VPC's IP range that lives in one Availability Zone. A subnet is **public** when its route table sends internet traffic (`0.0.0.0/0`) to an Internet Gateway, and **private** when it does not.

| Tier | Subnet | Why |
|---|---|---|
| Frontend (Nginx) | public `10.0.1.0/24` | it must receive requests from browsers |
| Backend (Node.js) | private `10.0.2.0/24` | only the frontend needs to talk to it |
| Database (RDS) | private `10.0.3.0/24` and `10.0.4.0/24` | only the backend needs to talk to it |

The rule I used: a tier is public only if users must reach it directly. RDS needs two subnets in two Availability Zones because an RDS subnet group requires that, even for a single database instance.

### 3. Internet Gateway and Route Tables

The **Internet Gateway** (IGW) is the door between the VPC and the internet. It allows a resource with a public IP to send and receive traffic. A **route table** is the list of rules that decides where a subnet's traffic goes. Part A uses three:

- Public route table: local VPC traffic, and `0.0.0.0/0` to the Internet Gateway.
- Private app route table: local VPC traffic, and `0.0.0.0/0` to the NAT Gateway.
- Private database route table: local VPC traffic only. The database subnets have no route to the internet at all.

### 4. How the frontend was deployed in the public subnet

The frontend is a small EC2 instance (Ubuntu 24.04, `t3.micro`) in the public subnet with a public IP. On first boot a user-data script installs Nginx, downloads the three frontend files (`index.html`, `style.css`, `app.js`) from a private S3 bucket and puts them in `/var/www/todo`. Nginx serves them on port 80, and everything under `/api/` is proxied to the backend's private IP on port 3000. The frontend code calls the relative URL `/api/tasks`, so no server address is hard-coded.

### 5. How the backend was deployed in the private subnet

The backend EC2 instance has **no public IP**. Its user data installs Node.js 22 (checked against a published SHA-256), downloads the backend bundle from the private S3 bucket, runs `npm ci --omit=dev` and starts the app as a `systemd` service (`node server.js`, port 3000, user `www-data`). The database settings are written into a `.env` file with permissions `600`. Only the frontend's Security Group can reach port 3000.

### 6. How RDS was deployed privately, and why it must never be public

The database is RDS MySQL 8.4 in the private DB subnets with `publicly_accessible = false` and encrypted storage. Its master password is generated by RDS and stored in AWS Secrets Manager, so it never appears in code. A database holds the data that matters most. If it were reachable from the internet, anyone could attempt to log in, scan it or attack it, and one weak password could mean a data breach. Keeping it private means the only way in is through the backend.

### 7. Why a NAT Gateway is needed

The backend sits in a private subnet, but at first boot it must download packages, the Node.js installer and its code. A **NAT Gateway** in the public subnet solves this: the private instance sends outbound requests to the NAT Gateway, which forwards them to the internet using its Elastic IP and returns the replies. It is **outbound-only**: the internet cannot start a connection to the private instance. The NAT Gateway is the main cost item of the design (see [Cost notes](#cost-notes)).

### 8. Security Groups for each tier

A Security Group is a stateful firewall attached to an instance. Rules reference other Security Groups, so a tier accepts traffic only from the tier before it.

| Security Group | Allowed inbound | From |
|---|---|---|
| `web-sg` (frontend) | TCP 80 | the internet (`0.0.0.0/0`) |
| `app-sg` (backend) | TCP 3000 | `web-sg` only |
| `db-sg` (database) | TCP 3306 | `app-sg` only |

There is no SSH rule. Administration uses AWS Systems Manager Session Manager through an IAM role on each instance.

---

## Part B: Production-ready 3-tier architecture

### 9. Why the frontend moved to a private subnet

In Part A the frontend instance has a public IP, so a web server is directly exposed to scans, brute-force attempts and attacks, and if it is replaced its address changes. In Part B the frontend has no public IP and is in a private subnet. The only public component is the load balancer, which becomes one controlled entry point. It can spread traffic over several instances, stop sending traffic to unhealthy ones, and later take TLS certificates or a web application firewall. This also reduces the attack surface: no public IP on any server.

### 10. Load balancers, and ALB versus NLB

A load balancer receives incoming traffic and distributes it across several targets, checking their health and removing failed ones.

| | Application Load Balancer (ALB) | Network Load Balancer (NLB) |
|---|---|---|
| OSI layer | 7 (HTTP/HTTPS) | 4 (TCP, UDP, TLS) |
| Routing | by path, host name, headers | by IP and port only |
| Health checks | HTTP path and status code | TCP connection (or HTTP) |
| Strengths | understands web requests, easy for web apps and APIs | very high throughput and low latency, static IP per AZ |

This application is plain HTTP and the health checks should look at real URLs (`/healthz`, `/api/health`), so Part B uses ALBs.

### 11. How the ALB is set up (design) and where it sits

Part B uses **two** ALBs:

- The **public ALB** is internet-facing. It lives in the two public subnets (one per Availability Zone) with Security Group `alb-public`, which accepts TCP 80 from the internet. This is the only public entry point.
- The **internal ALB** is private. It lives in the two private app subnets with Security Group `alb-internal`, which accepts TCP 80 only from the frontend tier. It spreads the frontend's API calls over the two backend instances.

### 12. Target Groups and their configuration

A Target Group is the list of instances a load balancer sends traffic to, with a health check.

| Target Group | Targets | Port | Health check |
|---|---|---|---|
| `web-tg` (behind the public ALB) | 2 frontend instances, one per AZ | 80 | `GET /healthz`, expects 200 (answered by Nginx itself) |
| `app-tg` (behind the internal ALB) | 2 backend instances, one per AZ | 3000 | `GET /api/health`, expects 200 (this also proves the database is reachable) |

Both use a 15 second interval, healthy after 2 passes, unhealthy after 3 failures and a 30 second deregistration delay.

### 13. Frontend, backend and RDS in private subnets

Each tier has one subnet per Availability Zone: private web `10.1.11.0/24` and `10.1.12.0/24`, private app `10.1.21.0/24` and `10.1.22.0/24`, private database `10.1.31.0/24` and `10.1.32.0/24`. All four EC2 instances have no public IP. RDS MySQL 8.4 runs as **Multi-AZ**, which keeps a standby copy in the second Availability Zone with automatic failover. The private subnets reach the internet only through the NAT Gateway, and reach S3 through a free S3 gateway endpoint.

### 14. How users reach the application

Users open the public ALB's DNS name in a browser. The ALB listens on port 80 and forwards to `web-tg`. Nginx on the chosen frontend instance serves the page, and calls to `/api/` are proxied to the **internal** ALB, which forwards them to `app-tg` and a backend instance. The backend queries RDS. Nginx stores the internal ALB name in a variable and uses the VPC resolver, so it looks the name up again regularly, because the load balancer's private addresses can change.

### 15. End-to-end connectivity test (user, load balancer, frontend, backend, database)

The test follows the real path. *Status: Part B is deployed. Both backend instances passed local health checks; that output was not saved in the repository. In the Console, both `app-tg` targets and both `web-tg` targets report **Healthy** ([`b09`](part-b-production/screenshots/part-b/b09-target-health.png), [`b09a`](part-b-production/screenshots/part-b/b09a-web-tg-target-health.png)), with health check paths `/api/health` and `/healthz` ([`b08b`](part-b-production/screenshots/part-b/b08b-app-tg-health-check-settings.png), [`b08c`](part-b-production/screenshots/part-b/b08c-web-tg-health-check-settings.png)). The app page and a `{"status":"ok","database":"connected"}` response were captured in a browser ([`b12`](part-b-production/screenshots/part-b/b12-app-browser.png), [`b13`](part-b-production/screenshots/part-b/b13-app-health.png)). The URL bar is not visible in either capture, so these screenshots do not prove that the browser reached the app through the public ALB. The curl commands below, the browser add/tick/delete test and the port 3306 test from the internet have not been recorded yet.*

```powershell
$alb = terraform output -raw app_url          # run in part-b-production
curl.exe -i "$alb/healthz"                    # public ALB -> Nginx
curl.exe -i "$alb/"                           # frontend page
curl.exe -i "$alb/api/health"                 # ALB -> Nginx -> internal ALB -> Node.js -> RDS
curl.exe -i -X POST "$alb/api/tasks" -H "Content-Type: application/json" -d "{\"title\":\"test from ALB\"}"
curl.exe -i "$alb/api/tasks"                  # the task comes back from MySQL
```

Then the browser test (add, tick and delete a task, reload to confirm persistence), the Target Group health in the Console (all targets `healthy`), and the negative tests: instances have no public IP, RDS is not publicly accessible, and a connection to the RDS endpoint on port 3306 from the internet times out.

### 16. Network security best practices applied

- Only the public ALB is reachable from the internet; every server and the database is in a private subnet with no public IP.
- Security Groups reference each other, so each tier accepts traffic only from the tier before it (`alb-public` to `web` to `alb-internal` to `app` to `db`). The database has no outbound rules, and every other tier's outbound traffic is limited to the ports it needs (the ALBs forward only to their own targets; the servers use 80 and 443 through the NAT Gateway, and the backend also uses 3306 to the database).
- No SSH anywhere. Systems Manager Session Manager is used, with IAM roles on the instances.
- Least-privilege IAM: each role can read only one S3 object, and only the backend role can read the RDS secret and the application credential secret.
- The S3 bucket blocks all public access, is encrypted and refuses non-TLS requests.
- Secrets live in Secrets Manager; the RDS master password and the application password are never in Terraform files, state, user data or logs.
- EC2 instances require IMDSv2, volumes and the database are encrypted, and the Terraform state, `.tfvars` and `.env` files are git-ignored.

---

## Part C: Comparison and reflection

### 17. Basic versus production-ready

| | Part A (basic) | Part B (production-ready) |
|---|---|---|
| **Security** | Web EC2 has a public IP and is directly exposed. App and DB are private. | Only the ALB is public. All servers and the database are private with tighter outbound rules. |
| **Scalability** | One instance per tier. Growing means resizing or building by hand. | A load balancer spreads traffic over two instances per tier, and more targets can be added to a Target Group (Auto Scaling would automate it; it is not included). |
| **Availability** | Single instance per tier in one AZ. If one fails, that tier is down. | Two AZs, health checks that stop sending traffic to a failed instance, and a Multi-AZ database with automatic failover. A single NAT Gateway is still a weak point for outbound traffic. |
| **Cost** | Lower: about 0.115 USD per hour at list prices. | Higher: about 0.217 USD per hour plus load balancer capacity charges, roughly double. |

### 18. Which one I would choose for production

I would choose the Part B design. It removes the public IP from the servers, is designed to survive the loss of an Availability Zone for most tiers (this has not been tested), and the load balancers distribute traffic only across healthy targets, so a failed instance is taken out of rotation. Part B does not replace a failed instance automatically: that is not implemented and would need Auto Scaling or another recovery mechanism. The extra cost is small compared with the cost of an outage or a breach. For production I would also add HTTPS on the ALB, Auto Scaling groups so failed instances are replaced automatically, and one NAT Gateway per AZ. Part A is fine for a learning lab or a prototype, but it has a public web server and single points of failure.

### 19. A challenge and how to handle it

*Challenge I hit during the Part B deployment: the permissions boundary blocked Secrets Manager.* On first boot, the backend user data on `m7-partb-app-1` (the "initializer") tried to read the RDS master credentials from AWS Secrets Manager and failed with an `AccessDeniedException` on `secretsmanager:GetSecretValue`. The error said that no permissions boundary allowed the action: the role's own policy granted it, but a permissions boundary limits what a role can do, so the boundary on the `m7-partb-*` roles (`m7-partb-role-boundary`) also has to allow it. The cloud-init final stage on that instance failed, and `m7-partb-app-2` (the "follower") stayed waiting for the initializer to publish the application password. This was found by reading the EC2 console output (system log) of both backend instances. It was resolved before the app instances became healthy: the same two instances later report **Healthy** in `app-tg`, whose health check is `/api/health` ([`b09`](part-b-production/screenshots/part-b/b09-target-health.png), [`b08b`](part-b-production/screenshots/part-b/b08b-app-tg-health-check-settings.png)). The boundary policy is not managed by this Terraform code, so the exact change made to it is not recorded in this repository. Lesson: when roles carry a permissions boundary, every action the instances need (here `secretsmanager:GetSecretValue`) must be allowed by both the role policy and the boundary.

> **Label:** the challenges below are **possible challenges** that this kind of deployment can run into. They are not a record of a problem I personally hit and fixed. Part B has since been deployed, but none of these scenarios has been tested deliberately in this project.

*Possible challenge: two backend instances sharing one database user.* With two backend servers, if each instance generated its own password for the application's MySQL user and set it in MySQL, the second instance would overwrite the password and the first instance's connections would start failing. The design in Part B (`part-b-production/secrets.tf` and the user-data scripts) avoids this with one shared secret in AWS Secrets Manager: one "initializer" instance creates the MySQL user and stores the password in the secret, and the other instance waits for it, checks that it can log in, and then writes its own `.env`. The password is designed never to go through Terraform, user data or logs. What the deployment evidence shows: this design ran in the Part B deployment. The EC2 console output shows `m7-partb-app-1` acting as the initializer and `m7-partb-app-2` as the follower waiting for the password, and both backend instances later report **Healthy** in `app-tg` on `/api/health`. What has not been independently verified: the follower's later log lines (the saved console output ends while it is still waiting), the logs after the boundary fix, and a deliberate race test with both instances starting at the same moment.

Other possible challenges, and how I would handle them:

- **Terraform and temporary AWS CLI credentials.** The Terraform AWS provider may not be able to read credentials created by `aws login`. The documented workaround is to export the short-lived session to environment variables for the current terminal only (see [Deploy, test and clean up](#deploy-test-and-clean-up)).
- **First-boot failures in user data.** If a server does not come up correctly, read `/var/log/user-data.log` through Session Manager.
- **Target Groups reporting `unhealthy`.** This can simply mean the instances are still installing software. Wait, then check the health check path and the Security Groups.

---

## Proof of work (screenshots)

*Part A: the screenshots were captured from my own AWS account after the deployment and are linked in the Evidence Screenshots table below. Part B: the screenshots were captured from my own AWS account after the Part B deployment and are shown in the Part B Evidence Screenshots table below. The full list and the file names are in [docs/screenshot-checklist.md](docs/screenshot-checklist.md).*

### Evidence Screenshots

Part A evidence, captured from my own AWS account in `ap-south-1`.

| Evidence | Screenshot |
|---|---|
| VPC | ![VPC](screenshots/part-a/a01-vpc.png) |
| Subnets | ![Subnets](screenshots/part-a/a02-subnets.png) |
| VPC resource map | ![VPC resource map](screenshots/part-a/a02b-vpc-resource-map.png) |
| Route tables | ![Route tables](screenshots/part-a/a03-route-tables.png) |
| Private app route table | ![Private app route table](screenshots/part-a/a03b-route-table-private-app.png) |
| Internet Gateway | ![Internet Gateway](screenshots/part-a/a04-internet-gateway.png) |
| NAT Gateway | ![NAT Gateway](screenshots/part-a/a05-nat-gateway.png) |
| Security Groups | ![Security Groups](screenshots/part-a/a06-security-groups.png) |
| App Security Group inbound rules | ![App Security Group inbound rules](screenshots/part-a/a06b-app-sg-inbound.png) |
| DB Security Group inbound rules | ![DB Security Group inbound rules](screenshots/part-a/a06c-db-sg-inbound.png) |
| EC2 instances | ![EC2 instances](screenshots/part-a/a07-ec2-instances.png) |
| RDS details | ![RDS details](screenshots/part-a/a08-rds-details.png) |
| RDS engine version | ![RDS engine version](screenshots/part-a/a08b-rds-engine-version.png) |
| Application in the browser | ![Application in the browser](screenshots/part-a/a09-app-browser.png) |
| API health check | ![API health check](screenshots/part-a/a10-api-health.png) |

#### Part A evidence index and limitations

What each existing screenshot shows, and what it does not. All 15 are captures from my own AWS account in `ap-south-1`. Part B screenshots are shown separately in the Part B section below.

| File | Assignment item | What it shows | Limitation |
|---|---|---|---|
| `a01-vpc.png` | VPC | VPC `m7-parta-vpc`, state Available, CIDR `10.0.0.0/16` | The list also shows a second, unnamed VPC that is not part of this project |
| `a02-subnets.png` | Subnets | Four subnets of the VPC (public, private app, two private DB) with CIDRs, in `ap-south-1a` and `ap-south-1b` | None |
| `a02b-vpc-resource-map.png` | Subnets, route tables, gateways | VPC resource map: 4 subnets, 4 route tables, internet gateway and NAT gateway | None |
| `a03-route-tables.png` | Route tables | Public route table: `0.0.0.0/0` to the Internet Gateway, plus the local route | The route table list is partly scrolled, so not every row is visible |
| `a03b-route-table-private-app.png` | Route tables | Private app route table: `0.0.0.0/0` to the NAT Gateway, plus the local route | Same partly scrolled list |
| `a04-internet-gateway.png` | Internet Gateway | `m7-parta-igw`, state Attached to `m7-parta-vpc` | The list also shows a second, unnamed gateway of another VPC |
| `a05-nat-gateway.png` | NAT Gateway | `m7-parta-nat`, state Available, in the public subnet, with its public IPv4 address | None |
| `a06-security-groups.png` | Security Groups | The three Part A Security Groups; inbound rule of `web-sg`: HTTP 80 from `0.0.0.0/0` | Shows only the rules of the selected group |
| `a06b-app-sg-inbound.png` | Security Groups | Inbound rule of `app-sg`: TCP 3000 from the web Security Group | The source ID is cut off in the column |
| `a06c-db-sg-inbound.png` | Security Groups | Inbound rule of `db-sg`: MySQL 3306 from the app Security Group | The source ID is cut off in the column |
| `a07-ec2-instances.png` | EC2 (extra proof) | Web and app instances running; the web instance has a public IPv4 address, the app instance has none | Does not show the subnet; placement is shown by `a02`, `a02b` and the Terraform files |
| `a08-rds-details.png` | RDS | `m7-parta-mysql` connectivity: Publicly accessible **No**, DB subnet group, VPC, port 3306 | Does not show the engine version (see `a08b`) |
| `a08b-rds-engine-version.png` | RDS | Engine version 8.4.11, `db.t4g.micro`, master user `admin` | Does not show the connectivity section (see `a08`) |
| `a09-app-browser.png` | Running application | The To-Do app loaded in a browser at the web instance's public address (URL bar visible, marked "Not secure" because the app is served over plain HTTP), with one task in the list | Shows the task in the list, not the moment it was added. The browser bookmarks bar is also visible |
| `a10-api-health.png` | Running application | `/api/health` opened in the browser at the same address (URL bar visible), response `{"status":"ok","database":"connected"}` | The browser bookmarks bar is also visible |

Not captured: a Session Manager session on a private instance (optional extra, listed in the checklist as `a11`).

### Part B: Production-Ready 3-Tier Architecture

#### Evidence Screenshots

Part B evidence, captured from my own AWS account in `ap-south-1`.

| Evidence | Screenshot |
|---|---|
| VPC | ![VPC](part-b-production/screenshots/part-b/b01-vpc-details.png) |
| Subnets | ![Subnets](part-b-production/screenshots/part-b/b02-subnets.png) |
| Route tables | ![Route tables](part-b-production/screenshots/part-b/b03-route-tables.png) |
| Route table subnet associations | ![Route table subnet associations](part-b-production/screenshots/part-b/b03a-rt-subnet-associations.png) |
| Public route table routes | ![Public route table routes](part-b-production/screenshots/part-b/b03b-rt-public-routes.png) |
| Private route table 1 routes | ![Private route table 1 routes](part-b-production/screenshots/part-b/b03c-rt-private-1-routes.png) |
| Private route table 2 routes | ![Private route table 2 routes](part-b-production/screenshots/part-b/b03d-rt-private-2-routes.png) |
| Private DB route table routes | ![Private DB route table routes](part-b-production/screenshots/part-b/b03e-rt-private-db-routes.png) |
| NAT Gateway | ![NAT Gateway](part-b-production/screenshots/part-b/b04-nat-gateway.png) |
| Security Groups | ![Security Groups](part-b-production/screenshots/part-b/b05-security-groups.png) |
| Public ALB Security Group inbound rules | ![Public ALB Security Group inbound rules](part-b-production/screenshots/part-b/b05a-sg-alb-public-inbound.png) |
| Internal ALB Security Group inbound rules | ![Internal ALB Security Group inbound rules](part-b-production/screenshots/part-b/b05b-sg-alb-internal-inbound.png) |
| Web Security Group inbound rules | ![Web Security Group inbound rules](part-b-production/screenshots/part-b/b05c-sg-web-inbound.png) |
| App Security Group inbound rules | ![App Security Group inbound rules](part-b-production/screenshots/part-b/b05d-sg-app-inbound.png) |
| DB Security Group inbound rules | ![DB Security Group inbound rules](part-b-production/screenshots/part-b/b05e-sg-db-inbound.png) |
| ALB details | ![ALB details](part-b-production/screenshots/part-b/b06-alb-details.png) |
| Load balancers | ![Load balancers](part-b-production/screenshots/part-b/b06a-load-balancers-list.png) |
| Internal ALB details | ![Internal ALB details](part-b-production/screenshots/part-b/b06b-internal-alb-details.png) |
| ALB listeners | ![ALB listeners](part-b-production/screenshots/part-b/b07-alb-listeners.png) |
| Internal ALB listeners | ![Internal ALB listeners](part-b-production/screenshots/part-b/b07a-internal-alb-listeners.png) |
| Target Group | ![Target Group](part-b-production/screenshots/part-b/b08-target-group.png) |
| Target Groups | ![Target Groups](part-b-production/screenshots/part-b/b08a-target-groups-list.png) |
| App Target Group health check settings | ![App Target Group health check settings](part-b-production/screenshots/part-b/b08b-app-tg-health-check-settings.png) |
| Web Target Group health check settings | ![Web Target Group health check settings](part-b-production/screenshots/part-b/b08c-web-tg-health-check-settings.png) |
| Target health | ![Target health](part-b-production/screenshots/part-b/b09-target-health.png) |
| Web Target Group target health | ![Web Target Group target health](part-b-production/screenshots/part-b/b09a-web-tg-target-health.png) |
| RDS details | ![RDS details](part-b-production/screenshots/part-b/b10-rds-details.png) |
| RDS connectivity | ![RDS connectivity](part-b-production/screenshots/part-b/b11-rds-connectivity.png) |
| Application in the browser | ![Application in the browser](part-b-production/screenshots/part-b/b12-app-browser.png) |
| Application health check | ![Application health check](part-b-production/screenshots/part-b/b13-app-health.png) |
| EC2 instances | ![EC2 instances](part-b-production/screenshots/part-b/b14-ec2-instances.png) |
| App-1 instance details | ![App-1 instance details](part-b-production/screenshots/part-b/b14a-ec2-app-1-details.png) |
| App-2 instance details | ![App-2 instance details](part-b-production/screenshots/part-b/b14b-ec2-app-2-details.png) |
| Private app subnet details | ![Private app subnet details](part-b-production/screenshots/part-b/b15-private-access-check.png) |
| Private app subnet routes | ![Private app subnet routes](part-b-production/screenshots/part-b/b15a-private-app-subnet-routes.png) |
| Session Manager session on App-1 | ![Session Manager session on App-1](part-b-production/screenshots/part-b/b16-session-manager-session.png) |
| SSM Agent status on App-1 | ![SSM Agent status on App-1](part-b-production/screenshots/part-b/b16a-ssm-agent-status-app-1.png) |
| Web-1 instance details | ![Web-1 instance details](part-b-production/screenshots/part-b/b17-web-instance-1-details.png) |
| Web-2 instance details | ![Web-2 instance details](part-b-production/screenshots/part-b/b18-web-instance-2-details.png) |

## Deploy, test and clean up

**Prerequisites:** Terraform 1.5 or newer, AWS CLI v2 with a profile named `devops` (region `ap-south-1`), PowerShell, and the Module 4 source folder.

```powershell
# 1. Build the application bundles (explicit allowlist; never reads .env)
.\scripts\build-bundles.ps1 -SourceRoot D:\AWS-3Tier-Todo-App

# 2. Part A (repeat in part-b-production for Part B)
Set-Location .\part-a-basic
terraform init
terraform validate
terraform plan -out tfplan
terraform apply tfplan
terraform output
```

If your CLI profile uses `aws login` credentials, the Terraform AWS provider cannot read them. Export the short-lived session for the current terminal only and run Terraform with an empty profile:

```powershell
$c = aws configure export-credentials --profile devops --format process | ConvertFrom-Json
$env:AWS_ACCESS_KEY_ID = $c.AccessKeyId; $env:AWS_SECRET_ACCESS_KEY = $c.SecretAccessKey; $env:AWS_SESSION_TOKEN = $c.SessionToken
terraform plan -var "aws_profile=" -out tfplan
```

### Part B: deployment and test instructions

> **Part B has been deployed** in `ap-south-1` with the steps below, and both Target Groups report all targets healthy (see the [Part B evidence table](#part-b-production-ready-3-tier-architecture-1)). Both backend instances passed local health checks. A Session Manager session on `m7-partb-app-1` and the configuration checks (no public IPv4 on any of the four instances, private app subnet routed through the NAT Gateway, RDS not publicly accessible) are captured in the evidence table. The test steps are otherwise only partly recorded: the curl output through the public ALB, the browser add/tick/delete test and a connectivity test from the internet (including RDS port 3306) have not been captured, so no result is claimed for them.

**Before deploying**

1. The `m7-partb-*` IAM roles need a permissions boundary. Part A's roles use `m7-parta-role-boundary`; the Part B code (`iam.tf`) sets `m7-partb-role-boundary`. Without a boundary the account allows, role creation may be denied at apply time.
2. Part B creates its own VPC (`10.1.0.0/16`), bucket, roles, RDS and state, so it does not change Part A. Both stay billed while they exist: the combined list-price estimate is about 0.33 USD per hour (see [Cost notes](#cost-notes)).
3. Build the bundles (`scripts\build-bundles.ps1`) and export fresh temporary credentials, as in the Part A steps above. Use a **new** plan file name; do not reuse the old plan files, which are out of date.

**Deploy (needs explicit approval before the apply step)**

```powershell
Set-Location .\part-b-production
terraform init
terraform validate
terraform plan -var "aws_profile=" -out partb-plan.tfplan   # review the plan first
terraform apply partb-plan.tfplan                            # creates billable resources
terraform output
```

**Test** (after the Target Groups report `healthy`, usually 5 to 10 minutes after the apply)

```powershell
$alb = terraform output -raw app_url
curl.exe -i "$alb/healthz"        # public ALB -> Nginx
curl.exe -i "$alb/api/health"     # ALB -> Nginx -> internal ALB -> Node.js -> RDS
curl.exe -i "$alb/api/tasks"      # data comes back from MySQL
```

Then open the `app_url` in a browser and add a task, check both Target Groups in the Console, and confirm the private-access checks (no public IPv4 on any instance, RDS not publicly accessible). Capture the screenshots listed in the [Part B evidence table](#part-b-production-ready-3-tier-architecture-1) and update that table only with files that really exist. Record the real outputs in the README at that point.

**Clean up (important: the NAT Gateway, load balancers and RDS are billed per hour):**

```powershell
terraform destroy          # run in part-a-basic, then in part-b-production
aws ec2 describe-nat-gateways --filter Name=state,Values=available,pending --region ap-south-1 --profile devops --query "NatGateways[].NatGatewayId"
aws elbv2 describe-load-balancers --region ap-south-1 --profile devops --query "LoadBalancers[].LoadBalancerName"
aws rds describe-db-instances --region ap-south-1 --profile devops --query "DBInstances[].DBInstanceIdentifier"
aws ec2 describe-addresses --region ap-south-1 --profile devops --query "Addresses[].PublicIp"
```

All four listing commands should return empty results after the destroy.

## Cost notes

Prices are **list prices for ap-south-1 (Mumbai) read from the public AWS price list on 2026-11-26**. They exclude free-tier credits, taxes, data transfer and the small Secrets Manager charge (not checked), so they are estimates, not a bill.

| Item | Price |
|---|---|
| NAT Gateway | 0.056 USD per hour, plus 0.056 USD per GB processed |
| EC2 `t3.micro` (Linux) | 0.0112 USD per hour |
| RDS `db.t4g.micro` MySQL, Single-AZ / Multi-AZ | 0.021 / 0.042 USD per hour |
| RDS gp3 storage, Single-AZ / Multi-AZ | 0.131 / 0.262 USD per GB-month |
| Application Load Balancer | 0.0239 USD per hour, plus 0.008 USD per LCU-hour |
| Public IPv4 address | 0.005 USD per hour |
| EBS gp3 | 0.0912 USD per GB-month |

Estimated hourly totals from those prices: **Part A about 0.115 USD per hour** (1 NAT, 2 EC2, 1 RDS, 2 public IPs, storage) and **Part B about 0.217 USD per hour plus LCU charges** (1 NAT, 4 EC2, Multi-AZ RDS, 2 ALBs, 3 public IPs including the ALB's, storage). Left running, that is roughly 2.8 and 5.2 USD per day. Part B assumes the public ALB is billed for one public IPv4 address per Availability Zone. Part B has switches for cost against availability: `db_multi_az`, `nat_gateway_per_az` and `db_backup_retention_days`.

## Security notes and known limitations

- **HTTP only.** The ALB listens on port 80. HTTPS needs a domain name and a certificate (ACM), which this assignment does not use.
- **No TLS between the backend and MySQL.** The Module 4 `db.js` has no SSL option, so the connection is unencrypted inside the private network. The init scripts use TLS for their own administrative connections. Adding an `ssl` option to the app would allow RDS `require_secure_transport`.
- **Lab settings.** RDS has no final snapshot in both parts, backups are off in Part A (1 day in Part B), deletion protection is off, the S3 bucket has `force_destroy` (it only holds two zips that can be rebuilt) and the application secret has no recovery window. These make the clean-up reliable; for real data they should be reversed (each one is a Terraform variable).
- **MySQL host pattern `%`.** The database user can connect from any host, but the network rule (`db-sg` accepts only `app-sg`) is what restricts access.
- **No Auto Scaling.** Part B has two fixed instances per tier. A failed instance is not replaced automatically.
- **One NAT Gateway by default** in Part B, so outbound internet access for the private tiers depends on one Availability Zone.

## Troubleshooting

| Symptom | What to check |
|---|---|
| Target Group shows `unhealthy` | Wait 5 to 10 minutes after apply (software is installed at first boot). Then check the health check path and Security Groups. |
| Instance finished but the app does not work | Open a Session Manager shell and read `/var/log/user-data.log` and `journalctl -u todo`. |
| `/api/health` returns 503 | The backend cannot reach the database: check `db-sg` and run `sudo /usr/local/sbin/todo-init-db.sh`. |
| `terraform plan` says "No valid credential sources" | Export the temporary session as shown above, or run `aws login --profile devops` again. |
| Plan fails on `filemd5` | Build the bundles first with `scripts\build-bundles.ps1`. |
