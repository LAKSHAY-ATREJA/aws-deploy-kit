# aws-deploy-kit

Terraform and GitHub Actions to run a containerised Python API on **AWS ECS Fargate**: private networking, a load balancer, secrets, autoscaling, alarms, a dashboard, and keyless CI/CD deploys through GitHub OIDC.

It deploys [invoice-agent](https://github.com/LAKSHAY-ATREJA/invoice-agent), a FastAPI service, but the `service` module works for any container that serves HTTP and has a health endpoint.

```
                 Internet
                    │
            ┌───────▼────────┐   public subnets (2 AZs)
            │  ALB :80/:443  │   drop invalid headers, TLS 1.3 policy
            └───────┬────────┘
                    │ only ALB → tasks (security-group reference)
            ┌───────▼────────┐   private subnets (2 AZs), no public IPs
            │ ECS Fargate    │   rolling deploy + circuit-breaker rollback
            │ 1..N tasks     │   CPU target-tracking autoscaling
            └──┬──────────┬──┘
   VPC endpoints│          │ secrets injected at start
   (ECR, Logs,  │          ▼
   Secrets, S3) │   Secrets Manager
                ▼
        CloudWatch Logs ──► alarms (5xx %, p95 latency, no healthy targets) ──► SNS
                         └► dashboard (requests, errors, latency percentiles, CPU/mem, error log query)
```

## What's in it

| Path | Purpose |
|---|---|
| `infra/modules/network` | VPC, public/private subnets across 2 AZs, optional NAT, interface + gateway VPC endpoints |
| `infra/modules/service` | ECR (immutable tags, scan on push, lifecycle), ECS cluster/service/task, ALB + target group + HTTP/HTTPS listeners, IAM execution and task roles, Secrets Manager, autoscaling |
| `infra/modules/service/observability.tf` | SNS alarm topic, 5xx-rate (metric math), p95 latency and healthy-host alarms, CloudWatch dashboard |
| `infra/envs/dev` | The dev environment wiring both modules together |
| `infra/bootstrap` | One-time: encrypted, versioned state bucket, plus the GitHub OIDC provider and a deploy role limited to this repo |
| `.github/workflows/infra.yml` | fmt, validate, tflint and checkov on every push. On `main`: build and push the image, plan, apply, wait for a stable service, smoke-test `/health` |

## Design decisions

- **No long-lived AWS keys in CI.** GitHub Actions assumes a role through OIDC. The trust policy accepts only this repository's `main` branch, its environments and its pull requests.
- **Tasks are not internet-facing.** They run in private subnets and only the load balancer's security group can reach them.
- **NAT is optional.** Dev uses VPC endpoints for ECR, Logs, Secrets Manager and S3 instead of a NAT gateway, which saves its fixed hourly cost. Turn `enable_nat` on when the app must call external APIs (for example, invoice-agent's optional LLM extractor).
- **Secrets stay out of Terraform state.** Terraform creates the Secrets Manager entry, but its value is set separately. The task's execution role, not the app, reads it at start.
- **Safe deploys.** Images are tagged with the Git SHA and the registry is immutable. ECS keeps 100% capacity during a rollout, and the deployment circuit breaker rolls back automatically if new tasks never become healthy.
- **Alarms on what users feel:** error rate, tail latency, and whether any healthy task is serving. Raw CPU is left to autoscaling.

## Deploy it

Prerequisites: an AWS account, Terraform 1.10 or later, AWS CLI v2 and Docker.

```bash
# 1. One-time bootstrap (admin credentials, locally)
cd infra/bootstrap
terraform init && terraform apply -var github_repository=LAKSHAY-ATREJA/aws-deploy-kit
#    -> outputs state_bucket and deploy_role_arn

# 2. In GitHub, repository variables:
#    AWS_DEPLOY_ROLE_ARN = <deploy_role_arn>
#    TF_STATE_BUCKET     = <state_bucket>
#    (optional) APP_REPOSITORY = owner/repo of the app to build

# 3. Push to main. The workflow builds the image, applies infra/envs/dev and smoke-tests /health.

# 4. Set the app secret once (it is not stored in Terraform):
aws secretsmanager put-secret-value \
  --secret-id invoice-agent-dev/ANTHROPIC_API_KEY --secret-string '...'
```

To deploy by hand instead, copy `infra/envs/dev/backend.hcl.example` to `backend.hcl`, then run `terraform init -backend-config=backend.hcl` and `terraform apply -var image_tag=<tag>`. Tear down with `terraform destroy` (dev sets `allow_destroy = true`).

**Rough dev cost** (ap-southeast-2, always on): ALB about USD 20/month, one 0.25 vCPU / 0.5 GB Fargate task about USD 10, and four interface endpoints across 2 AZs about USD 60. Adding NAT is about USD 35 more. Destroy dev when you aren't using it.

## Status

This is a portfolio project. The configuration is checked in CI with `terraform validate`, tflint (AWS ruleset) and checkov. It has not yet been applied to a live AWS account from this repository, so treat the first `apply` as a test run in a sandbox account.

## Licence

MIT
