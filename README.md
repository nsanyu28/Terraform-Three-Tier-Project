# Highly Available 3-Tier Architecture on AWS using Terraform

A complete, ready-to-run Terraform project that builds a production-style, **highly available 3-tier web architecture** across **two Availability Zones**.

> Reference guide this project follows: *"Create a Highly Available 3-Tier Architecture using Terraform"* by @midejoseph24 (Medium). The code here is an independently written, improved version (see [What's improved](#9-whats-improved-over-the-basic-version)).

---

## 1. Architecture

```
                         Internet
                            |
                    [ Internet Gateway ]
                            |
 +--------------------------- VPC 10.0.0.0/16 ---------------------------+
 |                          |                                            |
 |   AZ-a                   |                  AZ-b                      |
 |  +--------------------+  |  +--------------------+                    |
 |  | PUBLIC subnet      |  |  | PUBLIC subnet      |   TIER 1           |
 |  | Web EC2 (ASG)      |<-+->| Web EC2 (ASG)      |   Presentation     |
 |  | NAT Gateway        |  |  | NAT Gateway        |   + Public ALB     |
 |  +--------------------+  |  +--------------------+                    |
 |            |  Internal ALB (HTTP :80)  |                              |
 |  +--------------------+  |  +--------------------+                    |
 |  | PRIVATE subnet     |  |  | PRIVATE subnet     |   TIER 2           |
 |  | App EC2 (ASG)      |<-+->| App EC2 (ASG)      |   Application      |
 |  +--------------------+  |  +--------------------+                    |
 |            |   MySQL :3306             |                              |
 |  +--------------------+  |  +--------------------+                    |
 |  | PRIVATE subnet     |  |  | PRIVATE subnet     |   TIER 3           |
 |  | RDS Primary        |<-+->| RDS Standby        |   Database         |
 |  +--------------------+     +--------------------+   (Multi-AZ)       |
 +-----------------------------------------------------------------------+
```

**Traffic flow:** User -> Public ALB -> Web tier (Apache) -> `/app/` -> Internal ALB -> App tier -> RDS MySQL.

### Why it is "highly available"
| Layer | HA mechanism |
|---|---|
| Subnets | Every tier has one subnet in each of 2 AZs |
| Web + App | Auto Scaling Groups (min 2) spread over both AZs, replaced automatically if unhealthy |
| Load balancing | Public ALB and Internal ALB, both multi-AZ, with health checks |
| Outbound internet | One NAT Gateway per AZ (no cross-AZ single point of failure) |
| Database | RDS MySQL with `multi_az = true` (automatic failover to the standby) |

---

## 2. What is in this zip

| File | Purpose |
|---|---|
| `provider.tf` | Terraform + AWS provider version, region, default tags |
| `variables.tf` | Every tunable value with defaults and descriptions |
| `vpc.tf` | VPC (DNS hostnames enabled) + AZ lookup |
| `igw.tf` | Internet Gateway attached to the VPC |
| `subnets.tf` | 2 public, 2 private-app, 2 private-db subnets |
| `route_public.tf` | Public route table (0.0.0.0/0 -> IGW) + associations |
| `nat_gateway.tf` | 2 Elastic IPs + 2 NAT Gateways (one per AZ) |
| `route_private.tf` | App route tables (-> NAT) and an isolated DB route table |
| `alb_sg.tf` | Security groups: public ALB and internal ALB |
| `web_sg.tf` | Security group: web tier |
| `app_sg.tf` | Security group: app tier |
| `db_sg.tf` | Security group: database tier |
| `ec2.tf` | Amazon Linux 2023 AMI lookup + launch templates (web, app) |
| `auto-scaling-group.tf` | ASGs for web and app, CPU target-tracking policies |
| `alb.tf` | Public ALB, internal ALB, target groups, listeners |
| `rds.tf` | DB subnet group + Multi-AZ MySQL instance |
| `outputs.tf` | ALB DNS name, endpoints, IDs |
| `install-apache.sh` | User-data: installs Apache, writes a status page |
| `terraform.tfvars.example` | Sample variable overrides |
| `.gitignore` | Keeps state and secrets out of Git |

---

## 3. Prerequisites

1. **AWS account** with permission to create VPC, EC2, ELB, Auto Scaling, RDS and Secrets Manager resources.
2. **IAM user** with programmatic access (access key + secret key). For a lab, `AdministratorAccess` is simplest; for real use, scope it down.
3. **AWS CLI** installed and configured.
4. **Terraform >= 1.3.0** installed (`terraform -version`).
5. *(Optional)* An **EC2 key pair** if you want SSH, and your **public IP** (search "what is my IP").
6. *(Optional)* An **ACM certificate** in the same region if you want HTTPS.

> **Cost warning:** this stack is **not free-tier only**. 2 NAT Gateways, 2 ALBs, 4+ EC2 instances and a Multi-AZ RDS bill by the hour. Run `terraform destroy` as soon as you finish testing.

---

## 4. Step-by-step implementation

### Step 1: Install and verify tools
```bash
terraform -version
aws --version
```

### Step 2: Configure AWS credentials
```bash
aws configure --profile my-iam-user
# AWS Access Key ID, Secret Access Key, default region, output format (json)
aws sts get-caller-identity --profile my-iam-user   # confirms the login works
```

### Step 3: Unzip the project and enter the folder
```bash
unzip terraform-3tier-ha.zip
cd terraform-3tier-ha
```

### Step 4: Set your variables
```bash
cp terraform.tfvars.example terraform.tfvars
```
Edit `terraform.tfvars`:
```hcl
aws_region       = "us-east-1"
aws_profile      = "my-iam-user"     # the profile from Step 2
ssh_allowed_cidr = "203.0.113.10/32" # your IP, or "" to disable SSH
key_name         = "my-keypair"      # or null
certificate_arn  = ""                # ACM ARN to enable HTTPS + redirect
```
If the region has fewer than 2 AZs (rare) or you want 3 AZs, add a third CIDR to each of the three subnet lists in `variables.tf`.

### Step 5: Initialise
```bash
terraform init
```
Downloads the AWS provider and prepares the working directory.

### Step 6: Format and validate
```bash
terraform fmt
terraform validate
```

### Step 7: Review the plan
```bash
terraform plan -out=tfplan
```
Read every resource. You should see roughly 60+ resources to add (VPC, 6 subnets, IGW, 2 NATs, route tables, 5 security groups, 2 launch templates, 2 ASGs, 2 ALBs, 2 target groups, listeners, RDS).

### Step 8: Apply
```bash
terraform apply tfplan
```
Takes about **10 to 15 minutes** (RDS Multi-AZ and NAT Gateways are the slow parts). When done, outputs are printed.

### Step 9: Test the website
```bash
terraform output alb_dns_name
```
Open `http://<alb_dns_name>` in a browser.
- You see the **Presentation Tier** page with an Instance ID and AZ.
- Refresh several times: the Instance ID/AZ changes as the ALB rotates between instances.
- Click **"Call the Application Tier"** (`/app/`): you reach the **Application Tier** page through the internal ALB.

If you get `502/503` in the first minutes, wait: instances are still installing Apache and registering as healthy.

### Step 10: Verify resources in the AWS Console
| Console | What to check |
|---|---|
| VPC | 1 VPC, 6 subnets, 1 IGW, 2 NAT Gateways, route tables |
| EC2 > Instances | 2 web + 2 app instances, in different AZs |
| EC2 > Auto Scaling Groups | `three-tier-web-asg`, `three-tier-app-asg` |
| EC2 > Load Balancers | 1 internet-facing + 1 internal ALB; targets **healthy** |
| EC2 > Security Groups | alb, internal-alb, web, app, db |
| RDS | `three-tier-db`, **Multi-AZ = Yes**, Publicly accessible = No |

### Step 11: Prove the high availability (optional but impressive)
1. **Instance failure:** terminate one web instance in the console. The site keeps working; the ASG launches a replacement.
2. **Database failover:** RDS > your DB > Actions > **Reboot** > tick *Reboot with failover*. The endpoint stays the same and the standby takes over.
3. **Scaling:** raise CPU on an instance (e.g. `sudo dnf install -y stress-ng && stress-ng --cpu 2 --timeout 600`) and watch the ASG add instances (max 4).

### Step 12: Get the database password (managed by AWS)
The password is generated by RDS and stored in Secrets Manager, never in your code:
```bash
aws secretsmanager get-secret-value \
  --secret-id $(terraform output -raw rds_master_secret_arn) \
  --query SecretString --output text
```
The database is private, so connect from an **app-tier instance** (SSH through a web instance, then):
```bash
mysql -h <rds_endpoint_without_port> -u admin -p
```

### Step 13: Destroy everything
```bash
terraform destroy
```
Type `yes`. Confirm in the console that NAT Gateways, ALBs, EC2 and RDS are gone (they are the billing items).

---

## 5. Security group rules (who can talk to whom)

| Security group | Inbound | Source |
|---|---|---|
| `alb-sg` (public ALB) | 80, 443 | Internet |
| `web-sg` | 80 | `alb-sg` only |
| | 22 *(only if `ssh_allowed_cidr` set)* | Your IP |
| `internal-alb-sg` | 80 | `web-sg` only |
| `app-sg` | 80 | `internal-alb-sg` only |
| | 22 | `web-sg` (jump host) |
| `db-sg` | 3306 | `app-sg` only |

The DB accepts connections from the **application tier**, not the web tier. Each tier is reachable only from the tier directly above it.

---

## 6. Enabling HTTPS (optional)

1. Request or import a certificate in **ACM** in the same region.
2. Set `certificate_arn = "arn:aws:acm:..."` in `terraform.tfvars`.
3. `terraform apply`.

Result: port 443 listener is created and port 80 automatically redirects to HTTPS. TLS ends at the ALB, so the instances only need port 80.

---

## 7. Useful commands

| Command | What it does |
|---|---|
| `terraform init` | Download providers, prepare the folder |
| `terraform fmt` | Auto-format code |
| `terraform validate` | Check syntax and references |
| `terraform plan` | Preview changes |
| `terraform apply` | Create/update infrastructure |
| `terraform output` | Show outputs again |
| `terraform state list` | List managed resources |
| `terraform destroy` | Delete everything |

---

## 8. Troubleshooting

| Symptom | Likely cause and fix |
|---|---|
| `NoCredentialProviders` / auth error | Check `aws_profile` matches `aws configure --profile`, run `aws sts get-caller-identity` |
| ALB URL gives 502/503 | Targets still unhealthy. Wait 3 to 5 minutes; check EC2 > Target Groups > Targets |
| App targets never healthy | NAT or route missing (instances can't `dnf install`). Check `route_private.tf` applied and NAT is `Available` |
| `/app/` returns 503 from web page | Internal ALB targets not healthy yet, or `app-sg` rule missing |
| `InvalidParameterValue` on ALB/TG name | `project_name` too long (names max 32 chars) |
| `AddressLimitExceeded` | Elastic IP quota reached; release unused EIPs or request an increase |
| RDS engine version error | Set `db_engine_version` to a version available in your region |
| `DBSubnetGroupDoesNotCoverEnoughAZs` | Need DB subnets in at least 2 AZs |
| Destroy fails on RDS | `db_deletion_protection = true`? Set to false, apply, then destroy. Or set `db_skip_final_snapshot = true` |

Check an instance's boot log: `sudo cat /var/log/cloud-init-output.log`.

---

## 9. What's improved over the basic version

- **Internal ALB** between web and app tiers, matching the reference diagram (load balancer icons in the private layer).
- **NAT Gateway per AZ** instead of one shared NAT.
- **Launch Templates + ASGs only**: no stray standalone EC2 instances next to the ASGs.
- **Database isolated**: DB route table has no internet route.
- **RDS-managed password** in Secrets Manager (no password in code or state).
- **Optional HTTPS** with automatic HTTP -> HTTPS redirect, instead of a redirect with no certificate (which breaks the site).
- **SSH is opt-in** and limited to your IP; app tier is reachable only via the web tier.
- **IMDSv2 enforced**, encrypted EBS and RDS storage, latest Amazon Linux 2023 AMI via SSM parameter.
- **CPU target-tracking scaling** policies on both ASGs.
- Port 443 is not opened on instances, because TLS terminates at the ALB.

---

## 10. Next steps to harden for production

- Store Terraform state remotely (S3 bucket + DynamoDB lock table).
- Replace SSH with **AWS Systems Manager Session Manager** (add an IAM instance profile).
- Add a **WAF** on the public ALB, and Route 53 for a custom domain.
- Set `db_deletion_protection = true` and `db_skip_final_snapshot = false`.
- Add CloudWatch alarms and ALB access logs.
- Split into modules (`network`, `compute`, `database`) and use workspaces per environment.
