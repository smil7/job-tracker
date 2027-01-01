# Feature 7: AWS infrastructure with Terraform

**Status:** Written and planned. Branch `feat/terraform`. The bootstrap part is applied. The main stack is not applied yet.
**Files:** `infra/bootstrap/`, `infra/*.tf`.

## 1. What it does

All AWS resources of the app are in code. You can make them and remove them with one command. The region is `us-east-2`. There is no own domain: the app uses the free `https://<id>.cloudfront.net` address.

## 2. Why this solution

- **Terraform**, not clicks in the console: you can see each change before it happens (`terraform plan`), and you can remove everything (`terraform destroy`).
- **CloudFront** gives HTTPS without a domain.
- **ECS Fargate**: AWS operates the servers.
- **No NAT gateway**: the task is in a public subnet. This saves about $35 each month. The security group accepts only the load balancer.
- **The database is on Supabase.** AWS holds only the connection string, as a secret.

## 3. How it works

```mermaid
flowchart LR
    B["Browser"] -->|HTTPS| CF["CloudFront"]
    CF -->|"other paths"| S3[("S3: React build")]
    CF -->|"/api/* over HTTP + secret header"| ALB["Load balancer"]
    ALB --> T["Fargate task"]
    T --> DB[("Supabase")]
    B -->|login| C["Cognito"]
```

| File | Resources | Approximate USD each month |
|---|---|---|
| `bootstrap/main.tf` | State bucket, GitHub OIDC provider, deploy role | 0 |
| `network.tf` | VPC, 2 public subnets, security groups | 0 |
| `database.tf` | 2 empty secrets | 0.40 |
| `ecr.tf` | Image repository | less than 1 |
| `ecs.tf` | Cluster, task, service, roles, logs | 0 with 0 tasks; about 13 with 1 task (includes its public IP) |
| `alb.tf` | Load balancer and its 2 public IPs | about 24 |
| `frontend.tf` | S3 bucket, CloudFront | about 0 for one user |
| `auth.tf` | Cognito | 0 for one user |
| `monitoring.tf` | SNS email, alarms, budget | about 0 |

The prices are estimates. Look at Cost Explorer for the real numbers.

### Limit: HTTP between CloudFront and the load balancer

A load balancer needs an own domain to get an HTTPS certificate. Without one, the part from CloudFront to the load balancer is HTTP, and it carries the login token. The browser to CloudFront is HTTPS. The security group and the secret header make sure that only this distribution can call the load balancer, but they do not encrypt. To remove this limit, get a domain, or use a private load balancer with a CloudFront VPC origin.

### Other decisions

- The service starts with **0 tasks**. Set `desired_count = 1` after the first image and both secrets exist (Step 7).
- Terraform ignores new task definitions of the service, so a deploy is not undone. After you change the task in `ecs.tf`, deploy again to use the change.
- The React paths are rewritten by a CloudFront Function. CloudFront error pages are not used, because they would also change the 404 answers of the API.
- The GitHub trust rule uses the subject format with ids (`repo:owner@id/name@id`). This repository uses that format.

## 4. How to use it

Do this one time:

1. Run `aws login --profile jobtracker`.
2. In `infra/bootstrap/`, run `terraform init` and `terraform apply`.
3. Copy `infra/backend.hcl.example` to `infra/backend.hcl`. Put in the bucket name.
4. Copy `infra/terraform.tfvars.example` to `infra/terraform.tfvars`. Put in your email.

For each change, in `infra/`:

1. Run `terraform init -backend-config=backend.hcl` (first time only).
2. Run `terraform plan`. Read it.
3. Run `terraform apply`.

After the first apply:

1. Open the SNS email. Click the confirm link.
2. Make the Supabase project in **East US (Ohio)**, near the API.
3. Put the session pooler URL in the secret `jobtracker/database-url`.
4. Put the OpenRouter production key in the parameter `/jobtracker/openrouter-api-key`.

To remove everything, run `terraform destroy` in `infra/`. The bootstrap state bucket stays.
