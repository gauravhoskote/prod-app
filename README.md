# prod-app-monorepo

Monorepo containing application code and the Terraform infrastructure that deploys it to AWS. Currently a single app (`fast-api-app`) running on ECS Fargate in a single AWS account ("prod"). Designed to extend to more apps (1:1 with ECS tasks) and more AWS accounts/environments (e.g. staging) over time.

## Repo layout

```
apps/
  fast-api-app/              # FastAPI app source + Dockerfile + local docker-compose
.github/workflows/           # CI/CD (GitHub Actions)
iac/
  modules/                   # Reusable Terraform modules (account/environment-agnostic)
  container_definitions/     # ECS container definition JSON templates, per environment
    prod/
  stacks/                    # Per-account/environment root Terraform configs
    prod/
```

## Apps

### `apps/fast-api-app`

- FastAPI app, served via `gunicorn` + `uvicorn` workers on port **8080** (see `Dockerfile`).
- `GET /health` — health check endpoint, used by the ALB target group.
- `GET /docs` — FastAPI's built-in Swagger UI (automatic, not a route we wrote).
- Uses a **Qdrant** vector DB, reached via `QDRANT_URL` env var. In prod this is a sidecar container in the same ECS task, reachable at `http://localhost:6333` (containers in the same Fargate task share one ENI/network namespace — no per-container DNS names like docker-compose has). Locally, `docker-compose.yml` runs Qdrant as a separate container on the compose network, reachable at `http://qdrant:6333`.
- Local dev: `./local-run.sh` (wraps `docker compose up --build`). Qdrant's own dashboard is then at `http://localhost:6333/dashboard`.

Apps under `apps/` are expected to have a roughly 1:1 relationship with ECS tasks/services — a new app typically means a new `iac/container_definitions/<env>/<app>.json.tpl` and a new `module "..._ecs_service"` block in the relevant stack, not a new container squeezed into an existing task (sidecars like Qdrant are the exception, since they exist to support one specific app's task).

## Infrastructure (`iac/`)

Three top-level, parallel concerns:

- **`modules/`** — reusable, account/environment-agnostic building blocks. No hardcoded environment values.
- **`container_definitions/<env>/`** — ECS container definition JSON, as `templatefile()` templates. This is *app-shaped* information (which containers, ports, mount points) rather than environment-shaped, but lives per-environment so that an environment can structurally diverge (e.g. skip a sidecar) without hacky conditionals inside a shared JSON template. When two environments' container shape is genuinely identical, expect near-duplicate files between their subdirectories — accepted tradeoff, low risk since it's a small diffable file, not logic.
- **`stacks/<env>/`** — the actual root Terraform configs. Each stack wires modules together with real values (account, region, resource names) and owns its own Terraform state. Currently only `prod` exists.

### Modules

| Module | Purpose |
|---|---|
| `ecr` | ECR repository + lifecycle policy (expires untagged images after 7 days, keeps recent tagged ones) + optional cross-account pull policy. |
| `vpc` | VPC with public + private subnets across N AZs, IGW, NAT gateway (single by default). ALB lives in public subnets, ECS tasks in private subnets. |
| `alb` | Internet-facing ALB + target group (IP target type, for Fargate `awsvpc` mode) + HTTP listener. Accepts an optional `certificate_arn` for HTTPS (unused currently — see "Open items"). |
| `ecs-cluster` | ECS cluster with Container Insights + FARGATE/FARGATE_SPOT capacity providers. |
| `ecs-service` | The task definition + service for one app. Renders `container_definitions` from a template file (see below), creates the execution IAM role, a CloudWatch log group, and the service's security group. Supports optional EFS volume mounts and an optional ALB target group attachment. |
| `efs` | EFS file system + one mount target per given subnet + an access point (POSIX-permission gated) + a security group scoped by CIDR. Used for Qdrant's persistent storage. |
| `github-actions-ecr-role` | The OIDC trust (GitHub Actions → AWS, no static keys) + IAM role GitHub Actions assumes. Grants ECR push always; grants ECS deploy permissions (`RegisterTaskDefinition`, `UpdateService`, scoped `PassRole`) only when `ecs_cluster_name`/`ecs_service_name` are passed in. |

### Key design decision: Terraform seeds the task definition, CI/CD owns deploys

`ecs-service`'s task definition and service both have `lifecycle { ignore_changes = [...] }` on the fields CI/CD updates (`container_definitions`, `task_definition`). Terraform creates the *first* revision (seeded with `<ecr-repo>:latest`) to establish the family, IAM roles, log group, etc. — every deploy after that happens via the GitHub Actions `deploy` job registering a new revision directly against AWS, not through `terraform apply`. This is deliberate: without `ignore_changes`, a routine `terraform apply` would silently roll the service back to whatever image was in the `.tf` config, fighting the CI/CD pipeline.

### Currently deployed (`iac/stacks/prod`)

- Region: `us-east-1` (`terraform.auto.tfvars`).
- `fast_api_app_ecr` — the `fast-api-app` ECR repo.
- `github_actions_ecr_role` — role GitHub Actions assumes (see CI/CD below), scoped to ECR push on that repo + ECS deploy on the `prod` cluster's `fast-api-app` service.
- `vpc` — named `prod`.
- `fast_api_app_alb` — HTTP only (no custom domain / TLS yet), health check on `/health`.
- `ecs_cluster` — named `prod`.
- `qdrant_efs` — EFS for the Qdrant sidecar's `/qdrant/storage`.
- `fast_api_app_ecs_service` — the task (`fast-api-app` + `qdrant` containers, 512 CPU / 1024 MiB shared across both) and service, registered against the ALB's target group, tasks in the private subnets.

Terraform state/applies for this stack are managed via **Spacelift**, not run locally. The Spacelift stack's project root is `iac/stacks/prod`; its **Project globs** must include `iac/modules/**` and `iac/container_definitions/**` so that changes to those (outside the project root) still trigger a run.

## CI/CD (`.github/workflows/build-and-push-fast-api-app.yml`)

Triggers on push to `main` touching `apps/fast-api-app/**`, or manually via `workflow_dispatch`.

1. **`build-and-push` job** — builds the Docker image, pushes to ECR tagged with both the commit SHA and `latest`, outputs the exact image URI pushed.
2. **`deploy` job`** — fetches the currently-registered `fast-api-app` task definition, renders a new revision with just the image swapped in (`aws-actions/amazon-ecs-render-task-definition`), registers it and updates the ECS service, blocking until ECS reports the deployment stable (`aws-actions/amazon-ecs-deploy-task-definition`, `wait-for-service-stability: true`).

Auth is via GitHub's OIDC provider assuming `github-actions-fast-api-app-ecr-push` — **no static AWS keys**. Required repo config (Settings → Secrets and variables → Actions):
- Secret `AWS_ROLE_ARN` — the role's ARN (from `terraform output github_actions_role_arn`).
- Variables `AWS_REGION` (`us-east-1`) and `ECR_REPOSITORY` (`fast-api-app`).

**Known gotcha**: GitHub's OIDC `sub` claim uses the plain `repo:owner/repo:ref:refs/heads/branch` form *unless* the account or repo has ever been renamed/transferred, in which case GitHub permanently sends the immutable-ID form `repo:owner@ownerId/repo@repoId:ref:...` instead. This repo hit that — the trust policy's `github_repo` value in `iac/stacks/prod/main.tf` is deliberately the ID-qualified form, not the plain one. If you ever see `AssumeRoleWithWebIdentity` `AccessDenied` after everything else looks right, check CloudTrail's `Username` field on the denied event for the actual `sub` GitHub sent.

## Open items / known gaps

- **No custom domain or HTTPS** — the app is only reachable via the ALB's auto-generated DNS name over HTTP. `alb` module already supports a `certificate_arn` input for HTTPS; just unused.
- **Qdrant has no external endpoint** — only reachable at `localhost:6333` from within the same task. No ALB exposure, no ECS Exec enabled. Getting to its dashboard currently requires either enabling `enable_execute_command` on the service for SSM port-forwarding, or adding a second ALB listener/target group (which raises an auth question, since Qdrant has none by default).
- **EFS mount auth is network + POSIX permission gated, not IAM** (`iam = "DISABLED"` in the volume's `authorization_config`) — avoids the `ecs-service` module needing to own a task role just for this. Revisit if stronger isolation is needed.
- **Single NAT gateway** (cost-optimized default in the `vpc` module) — an AZ outage taking down the NAT gateway's AZ affects egress for tasks in the other AZ too. `single_nat_gateway = false` fixes this at the cost of one more NAT gateway.
- **Single AWS account** — everything currently lives in one "prod" account. Multi-account/multi-environment support (e.g. `iac/stacks/staging/`) is a stated future direction; the `container_definitions/<env>/` and `modules/` split already anticipates it, but no second stack exists yet.

## Conventions

- Tags: `{ project = "prodapp" }` by default across modules (all modules accept a `tags` variable).
- ECS task definition `family` is always set equal to the service name — CI/CD relies on this (`aws ecs describe-task-definition --task-definition "$ECS_SERVICE"`).
- Modules never hardcode environment-specific values (account ID, region come from `data` sources where needed) — that's the `stacks/` layer's job.
- Terraform `for_each`/`count` referencing another resource's not-yet-created output (e.g. wiring an ALB's security group into a service created in the same apply) must key by index/static value, not by the unknown value itself (`toset(list_of_unknown_values)` fails at plan time) — see `ecs-service/main.tf`'s `from_security_groups` rule for the pattern used throughout.
- `templatefile()` paths passed between modules must be wrapped in `abspath()` at the call site — relative paths resolve against the module *containing the `templatefile()` call*, not the caller, so a plain relative path breaks once the template lives in a different module's directory tree (see `container_definitions_template` in `iac/stacks/prod/main.tf`).
