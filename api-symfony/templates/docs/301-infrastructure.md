# 301 — Infrastructure: Terraform Module Structure and Provisioning

This document covers the Terraform module structure, how to provision each
environment, how to manage infrastructure changes, and FrankenPHP worker tuning
for baseline and spike scenarios.

For the private subnet migration path, see `304-infrastructure-migration.md`.

## Module Structure

All Terraform code lives under `infra/`. The structure is:

```
infra/
├── bootstrap/                  # One-time bootstrap (run once, never again)
├── main/                       # Shared infrastructure (VPC, ALB, ECR)
├── modules/
│   ├── networking/             # VPC + ALB module (consumed by main)
│   ├── ecr/                    # ECR repository module (consumed by main)
│   ├── ecs/                    # ECS Fargate module (consumed by environments)
│   └── rds/                    # RDS PostgreSQL module (consumed by environments)
└── environments/               # Per-environment stacks (to be provisioned next)
```

### `infra/bootstrap/`

Creates the S3 bucket and DynamoDB table used as Terraform remote state backend
for all other modules. Run this once before anything else. It uses a **local
backend** (no remote state for the bootstrap itself).

Resources created:

- S3 bucket: `<project>-terraform-state`
- DynamoDB table: `<project>-terraform-locks`

### `infra/main/`

Creates shared infrastructure consumed by all environments. Uses `backend "s3"`
with the bucket created in bootstrap.

Resources created:

- VPC with public subnets across two availability zones
- Application Load Balancer (one shared ALB; environments use host-based
  routing)
- ECR registry for Docker images

Remote state key: `main/terraform.tfstate`

### `infra/modules/`

Reusable modules. Never apply these directly — they are consumed by `main/` and
`environments/`.

| Module        | Consumed by                                               |
| ------------- | --------------------------------------------------------- |
| `networking/` | `infra/main/`                                             |
| `ecr/`        | `infra/main/`                                             |
| `ecs/`        | `infra/environments/{preview,staging,production}/`        |
| `rds/`        | `infra/environments/{preview-shared,staging,production}/` |

### Provider versions

```hcl
terraform {
  required_version = ">= 1.5"
  required_providers {
    aws        = { source = "hashicorp/aws",       version = "~> 5.0" }
    cloudflare = { source = "cloudflare/cloudflare", version = "~> 4.0" }
    random     = { source = "hashicorp/random",    version = "~> 3.0" }
  }
}
```

The AWS provider region is set via the `aws_region` variable (default:
`eu-west-1`). Override with `TF_VAR_aws_region`.

## Bootstrap and Main Provisioning

Follow these steps in order. Environments are provisioned once each is available.

### 1. Bootstrap (run once)

```bash
cd infra/bootstrap
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

Note the outputs:

```bash
terraform output
```

Record all three outputs — you will reference them when initialising all other
modules:

| Output                    | Used as                                              |
| ------------------------- | ---------------------------------------------------- |
| `state_bucket_name`       | `-backend-config="bucket=..."` in every init         |
| `lock_table_name`         | `-backend-config="dynamodb_table=..."` in every init |
| `github_actions_role_arn` | `AWS_ROLE_ARN` GitHub secret                         |

### 2. Main shared infrastructure

```bash
cd infra/main
terraform init \
  -backend-config="bucket=<state_bucket_name>" \
  -backend-config="key=main/terraform.tfstate" \
  -backend-config="region=<aws_region>" \
  -backend-config="dynamodb_table=<locks_table_name>"
terraform plan -out=tfplan
terraform apply tfplan
```

Note the outputs:

```bash
terraform output
```

Record `ecr_repository_url`, `alb_dns_name`, `vpc_id`, `public_subnet_ids` —
environments read these via remote state, but you will need `ecr_repository_url`
for the GitHub Actions `ECR_REGISTRY` variable (see `001-project-setup.md` Step
5).

## Infrastructure Change Workflow

Infrastructure changes split into two categories depending on which module is
affected.

### `infra/main/` — apply from a DevOps workstation

Changes to shared infrastructure (VPC, ALB, ECR) are applied locally. There is
no GitHub Actions workflow for this module — the IAM permissions required
(networking, IAM role lifecycle) are too broad to grant to an automated pipeline.
Apply from a controlled DevOps workstation with appropriate AWS credentials.

```bash
cd infra/main
terraform init \
  -backend-config="bucket=<TF_STATE_BUCKET>" \
  -backend-config="key=main/terraform.tfstate" \
  -backend-config="dynamodb_table=<TF_LOCK_TABLE>" \
  -backend-config="region=<aws_region>"
terraform plan -out=tfplan
# Review the plan output carefully before proceeding
terraform apply tfplan
```

After applying, check whether any outputs have changed (e.g.
`ecr_repository_url`, `vpc_id`, subnet IDs) and update the corresponding GitHub
Actions variables if needed.

### Always plan before apply

Never run `terraform apply` without reviewing the plan first. Use `-out=tfplan`
to produce a plan file and pass it to `apply` to guarantee that exactly what was
reviewed is what gets applied.

## External Service Dependencies

| Service         | Provider / SKU                         | Role                                                 |
| --------------- | -------------------------------------- | ---------------------------------------------------- |
| PostgreSQL 18   | AWS RDS `db.t4g.micro`                 | Primary datastore (managed, private subnet)          |
| DNS             | Cloudflare (unproxied CNAME to ALB)    | Name resolution for all environment domains          |
| Load balancer   | AWS ALB (shared across environments)   | TLS termination via ACM wildcard; host-based routing |
| Image registry  | AWS ECR                                | Docker image storage per environment                 |
| Secrets         | AWS SSM Parameter Store (SecureString) | Runtime secret injection at ECS task startup         |
| Log aggregation | AWS CloudWatch Logs                    | Application and task logs (7–90 day retention)       |
| Error tracking  | Sentry (production only)               | Unhandled exception capture; `SENTRY_DSN` in SSM     |

When the first outbound HTTP integration is introduced, apply the circuit breaker
and timeout pattern from `docs/204-external-http-clients.md`.

## Cross-References

- `303-database-migrations.md` — database security model, credential tiers, SSM
  parameter layout, bootstrap and migration ECS tasks, preview shared RDS
- `304-infrastructure-migration.md` — migrate ECS tasks from public to private
  subnets (required for PCI-DSS, SOC 2, and other compliance frameworks)
- `docs/adr/003-infrastructure.md` — architectural decision record explaining
  the public-subnet default and security posture
