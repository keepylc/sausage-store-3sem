# Sausage Store

![Sausage Store](https://user-images.githubusercontent.com/9394918/121517767-69db8a80-c9f8-11eb-835a-e98ca07fd995.png)

Sausage Store is a small shop application used for the 3rd-semester
Infrastructure-as-Code project. It has an Angular frontend, a Spring Boot
backend and a Go `backend-report` service. Local development uses H2; the
Kubernetes deployment uses PostgreSQL and MongoDB. The same repository contains
all three course parts: Terraform + GitLab CI + Checkov + Terratest, Ansible +
Vault, and Docker images + Helm + Nexus + ArgoCD.

See the [submission checklist](docs/submission-checklist.md) for the course
deliverables.

## Architecture

```text
Browser
   |
   v
frontend ──> backend ──> PostgreSQL
   |            |
   |            └── reads kv/sausage-store from Vault on the dev VM (:8200)
   └────> backend-report ──> MongoDB
```

- **Terraform (`infra/`)** creates the network, prod security group and the
  `vm-dev` / `vm-prod` VMs. State is stored in GitLab's HTTP Terraform backend.
- **Ansible (`ansible/`)** installs Docker on `vm-dev` and runs Vault in dev mode
  on port `8200`.
- **Helm (`sausage-store-chart/`)** deploys frontend, backend, backend-report,
  PostgreSQL and MongoDB with resource requests/limits that fit the course
  quota.
- **ArgoCD** installs the chart from Nexus into the issued namespace. Auto-sync
  is enabled; pruning and self-healing are disabled (`prune: false`,
  `selfHeal: false`).

## Repository layout

```text
.
├── .gitlab-ci.yml              # OPERATION-driven pipeline: terraform / ansible / k8s
├── .yamllint                   # syntax checks for plain YAML
├── infra/                      # Terraform: VPC, subnet, SG, vm-dev, vm-prod, outputs
│   ├── terraform.rc            # Yandex Cloud provider mirror for the CI runner
│   ├── .checkov.yml            # Checkov config (soft-fail) and custom policies
│   ├── custom_policies/        # custom policy: instances must have labels
│   └── test/                   # Terratest VM and security-group checks
├── ansible/                    # Docker/Vault roles, inventory, playbook
├── backend/, frontend/, backend-report/  # application sources and Dockerfiles
├── sausage-store-chart/        # umbrella chart and subcharts
├── docs/argocd/                # Application manifest and ArgoCD UI runbook
├── docs/submission-checklist.md# course checklist mapping and submission links
└── README.md                   # this runbook
```

## Current deployment (2026-12-21)

| Item | Value |
| --- | --- |
| Public GitHub repository | <https://github.com/keepylc/sausage-store-3sem> |
| Course GitLab fork | <https://cloud-services-engineer.gitlab.students-projects.ru/s15849725/sausage-store-3semester> |
| Yandex Cloud / folder | `cloud-brailserver` / `b1gujdcg7oeo2ven4css` / `b1ghv4fnphto7fnpj44g` |
| Terraform state | GitLab project `225`, state `sausage-store` |
| VMs | `vm-dev` `89.169.141.226`, `vm-prod` `89.169.148.155` |
| Vault | <http://89.169.141.226:8200>, dev mode, KV v2 `kv/sausage-store` |
| Kubernetes namespace | `ep-namespace-1ba945ed6f7d40bf80740697-g1` |
| ArgoCD project / Application | `s15849725` / `sausage-store-s15849725` |
| ArgoCD Application URL | <https://argocd.infra.students-projects.ru/applications/sausage-store-s15849725> |
| Ingress | <https://s15849725.2sem.students-projects.ru> |
| Nexus Helm repository | <https://nexus.infra.students-projects.ru/repository/s15849725-helm/> (`s15849725-helm`) |
| Deployed chart / image tag | `1.0.28` / `cba86c42` |
| Docker Hub images | `keepylc/sausage-backend`, `keepylc/sausage-frontend`, `keepylc/sausage-backend-report` |

The course GitLab fork runs the CI pipelines; the public GitHub repository is
the submission copy and both are kept in sync. ArgoCD shows **Healthy / Synced**;
all pods in the namespace are `Running`, the ingress returns the frontend, and
`/api/products` returns product data from PostgreSQL. Secrets (Vault token,
database passwords, service-account key) are not stored in this repository; they
live in ArgoCD values and masked CI/CD variables.

## Implementation notes for the reviewer

- The shared runner has a shell executor and a Docker executor; image-based jobs
  are tagged `docker`, and the `docker` / `helm` / `checkov` images clear their
  entrypoints so GitLab runs shell scripts.
- `infra/terraform.rc` is loaded through `TF_CLI_CONFIG_FILE` because
  `registry.terraform.io` is geo-blocked from the runner; providers are installed
  from the Yandex Cloud mirror.
- `infra/terraform.tfvars` intentionally contains no values: Terraform's
  `terraform.tfvars` overrides `TF_VAR_*`, so real values come only from CI/CD
  variables.
- The Ansible job passes the inventory explicitly (`-i inventory/vm.yml`): the
  runner checkout directory is world-writable, so Ansible ignores `ansible.cfg`
  placed there.
- The namespace enforces PodSecurity `restricted`: all workloads run as non-root
  with numeric users/groups, `allowPrivilegeEscalation: false`, dropped
  capabilities and `seccompProfile: RuntimeDefault`. The images use
  `eclipse-temurin:16-jdk-alpine`, `nginxinc/nginx-unprivileged:1.27-alpine` and
  non-root users for backend and backend-report.
- Backend-report HPA is disabled by default (`backend-report.hpa.enabled=false`)
  because the course cluster has no metrics-server; enabling it would make the
  Application `Degraded`. Backend uses the `Recreate` strategy so the rolling
  update temporarily does not exceed the namespace memory-request quota.
- `mongodb-init` is a regular idempotent Job (no Helm hook annotations) so ArgoCD
  runs it after MongoDB is ready; it creates the `reports` user only if missing.
- No NetworkPolicy is required in the assigned namespace: pods can reach Vault on
  the dev VM, and the live backend successfully read `kv/sausage-store` and
  served `/api/products`. Backend liveness tolerates about 3m15s of Java startup
  (the live pod started in about 20s).
- The ArgoCD Application is named `sausage-store-s15849725` because other
  students deploy Applications named `sausage-store` in the shared ArgoCD.
- Vault runs in dev mode for the course: in-memory storage, no TLS, root token in
  the container log. This is intentional for the exercise; production would use
  persistent storage and proper auth.

## Prerequisites

### Accounts and services

- Yandex Cloud folder, cloud/folder IDs and a service-account key JSON
  (`authorized_key.json`). The key is never committed. The folder needs quota
  for two VMs (2 vCPU / 2 GB each); ask the curator if the quota is exhausted.
- An SSH key pair. The public key goes to `TF_VAR_ssh_public_key`; the private
  key goes to the `SSH_PRIVATE_KEY` File variable.
- A project on the course GitLab with CI/CD variables configured and a runner
  capable of running `docker:24-dind` for the `k8s` pipeline.
- Docker Hub account/namespace and an access token.
- Access to the course Nexus with an existing **hosted Helm** repository.
- A Kubernetes namespace issued at
  <https://infra.education-services.ru/activate/devops-magistracy-project-3sem>.
- An ArgoCD project named after the GitLab login, with destination
  `https://kubernetes.default.svc` and the issued namespace.

### Local tools (static validation only)

| Tool | Version used in CI / notes |
| --- | --- |
| Terraform | `>= 1.5.0`; CI image `hashicorp/terraform:1.5.7` |
| Ansible + ansible-lint | `ansible-core` 2.17.x in CI; `community.docker` collection |
| Helm | 3.x; CI image `alpine/helm:3.14.4` |
| Go | 1.21+; only needed to compile/vet Terratest locally |
| yamllint | 1.x |
| Docker | Optional locally; required to build images outside CI |
| Checkov | Optional locally; CI image `bridgecrew/checkov:3.2.0` |
| `yc` CLI | Optional; useful for manual cloud checks |

Live cloud, GitLab, Nexus and ArgoCD access is **not** required for local
validation; those checks run in CI or the prepared course environment.

## CI/CD variables

Set these in **Settings → CI/CD → Variables**. Mask tokens/passwords and prefer
**File** type for key material.

### Pipeline selector

| Variable | Required | Purpose |
| --- | --- | --- |
| `OPERATION` | Yes | `terraform` (default), `ansible` or `k8s`. Each job has explicit `rules:` for its operation. |
| `TF_STATE_NAME` | No | Terraform state name; defaults to `sausage-store`. |

### `OPERATION=terraform`

| Variable | Required | Purpose |
| --- | --- | --- |
| `AUTHORIZED_KEY` | Yes | Base64-encoded service-account key JSON, on one line, masked. |
| `TF_VAR_cloud_id` | Yes | Yandex Cloud ID. |
| `TF_VAR_folder_id` | Yes | Yandex Cloud folder ID. |
| `TF_VAR_ssh_public_key` | Yes | Public SSH key installed on both VMs. |
| `TF_HTTP_PASSWORD` | No | Fallback GitLab personal access token with `api` scope if `CI_JOB_TOKEN` cannot access the Terraform state. |
| `TF_HTTP_USERNAME` | No | Username for the fallback token; defaults to `gitlab-ci-token`. |

`AUTHORIZED_KEY` must decode to the JSON key:

```bash
base64 -i authorized_key.json | tr -d '\n'   # macOS; use base64 -w0 on Linux
```

By default state authentication uses `CI_JOB_TOKEN`. Set the two optional
`TF_HTTP_*` variables only when the fallback token is needed.

### `OPERATION=ansible`

| Variable | Required | Purpose |
| --- | --- | --- |
| `DEV_VM_IP` | Yes | Dev VM public IP. Set it manually for the `OPERATION=ansible` pipeline: copy it from the `apply` job's `dev_vm_ip.env` dotenv artifact or run `terraform output -raw vm_dev_external_ip`. `apply` runs only in `OPERATION=terraform` pipelines, so the artifact cannot be passed across pipelines automatically. |
| `SSH_PRIVATE_KEY` | Yes | Private SSH key for `ubuntu@<dev-vm-ip>`, added as a masked **File** variable. It must match `TF_VAR_ssh_public_key`. |

### `OPERATION=k8s`

| Variable | Required | Purpose |
| --- | --- | --- |
| `DOCKERHUB_USERNAME` | Yes | Docker Hub namespace for the three `sausage-*` images. |
| `DOCKERHUB_TOKEN` | Yes | Docker Hub access token (masked). |
| `NEXUS_URL` | Yes | Nexus base URL, for example `https://nexus.infra.students-projects.ru` (no trailing slash). |
| `NEXUS_HELM_REPO` | Yes | Name of the existing Nexus **hosted Helm** repository. |
| `NEXUS_USER` | Yes | Nexus user allowed to upload to the hosted Helm repository. |
| `NEXUS_PASSWORD` | Yes | Nexus password (masked). In the course Nexus the username and password are both the student GitLab login; do not change the Nexus password through SSO, or CI basic auth can start returning `401`. |

For the manual ArgoCD step, save the Vault token as a masked `VAULT_TOKEN`
variable (or another secure local store). It is not consumed by the CI jobs; it
is pasted into the Application values as `global.vault.vaultToken`.

Run Terraform first, then Ansible, then the `k8s` pipeline; Vault secrets and
ArgoCD have manual steps.

### 1. Terraform, Checkov and Terratest

Run a pipeline with `OPERATION=terraform`:

1. `security_scan` runs Checkov in the `tests` stage with `soft-fail: true`;
   failed checks stay visible but do not block deployment.
2. `plan` runs `terraform init` and saves `infra/tfplan`.
3. `apply` runs automatically after a successful `plan`, applies the saved plan
   and exports `DEV_VM_IP` through a dotenv artifact for later jobs in the same
   pipeline. Save that value as a CI/CD variable before running
   `OPERATION=ansible`.
4. `terratest` runs after `apply`, reads the applied state outputs and checks VM
   names/IPs and the prod security group. It is blocking
   (`allow_failure: false`) and never calls `InitAndApply` or `destroy`.
5. `destroy` is manual only and is used for teardown.

The shared Docker runner cannot reach `registry.terraform.io` directly
(HashiCorp geo-block), so `TF_CLI_CONFIG_FILE` points to `infra/terraform.rc`,
which installs providers through the Yandex Cloud mirror
`https://terraform-mirror.yandexcloud.net/`.

### 2. Ansible and Vault

Run a pipeline with `OPERATION=ansible`. The `ansible-deploy` job installs
`ansible-core`, the `community.docker` collection and `openssh-client`, runs an
Ansible syntax check and then applies `ansible/vault-playbook.yml`. It never
prints container logs, because they contain the Vault root token.

The playbook installs `docker.io` and `python3-docker`, enables Docker, adds the
SSH user to the `docker` group, starts `hashicorp/vault:1.17` with
`server -dev`, publishes `8200:8200`, and waits for `/v1/sys/health`.

#### Manual Vault setup (on the dev VM)

Vault dev mode is auto-initialized and auto-unsealed; there is no
`vault operator unseal` step. The generated root token is printed only to the
container log, so read it on the VM and do not commit it:

```bash
ssh -i <private-key> ubuntu@<dev-vm-ip>
docker logs vault 2>&1 | grep -E 'Unseal Key|Root Token'
docker exec -it vault sh
export VAULT_ADDR=http://127.0.0.1:8200
vault login                    # paste the root token from the logs
vault status                   # Initialized true, Sealed false
vault secrets enable -path=kv kv-v2   # skip if the kv mount already exists
vault kv put kv/sausage-store \
  spring.datasource.username='<POSTGRES_USER>' \
  spring.datasource.password='<POSTGRES_PASSWORD>' \
  spring.data.mongodb.uri='<MONGODB_URI>'
vault kv get kv/sausage-store
```

The KV mount must stay `kv` (KV v2) and the path `sausage-store`, because the
backend imports `vault://kv/sausage-store`. The values must match the
PostgreSQL/MongoDB settings in `sausage-store-chart/values.yaml` or the values
overridden in ArgoCD. The `backend-report` service has no Vault client; its
`backend-report.env.db` value in ArgoCD must use the same MongoDB URI.

Dev mode keeps data in memory: a container restart loses the secrets and
generates a new root token, so repeat the steps above after a restart. Save the
token for the ArgoCD step as the masked `VAULT_TOKEN` variable. Never commit it.

### 3. Kubernetes images and Helm chart

Run a pipeline with `OPERATION=k8s`:

```text
build-and-push-images (automatic)
  -> package-helm-chart (manual)
  -> record CI_COMMIT_SHORT_SHA and chart version 1.0.$CI_PIPELINE_IID
  -> configure ArgoCD
  -> Sync -> Healthy / Sync OK
```

`build-and-push-images` builds `sausage-backend`, `sausage-frontend` and
`sausage-backend-report`, tagging each with `$CI_COMMIT_SHORT_SHA` and `latest`.
The backend receives `VERSION=0.0.1-$CI_COMMIT_SHORT_SHA` so its JAR name
matches the Dockerfile. After that job succeeds, start `package-helm-chart`
manually. It packages the chart as `sausage-store-1.0.$CI_PIPELINE_IID.tgz` and
uploads it to `$NEXUS_URL/repository/$NEXUS_HELM_REPO/`.

Use the immutable SHA tags, not `latest`, in ArgoCD. Do not commit the generated
`.tgz`.

### 4. Manual ArgoCD setup

Follow [docs/argocd/README.md](docs/argocd/README.md) for the UI steps. Use the
chart version `1.0.<pipeline-iid>` produced by `package-helm-chart`, the
immutable `CI_COMMIT_SHORT_SHA` image tags (not `latest`), the namespace
`ep-namespace-1ba945ed6f7d40bf80740697-g1`, the Vault host/token, and ingress host
`s15849725.2sem.students-projects.ru`.

[docs/argocd/application.yaml](docs/argocd/application.yaml) enables auto-sync
with `prune: false` and `selfHeal: false`: new chart revisions are synced
automatically, but removed resources are kept and manual cluster changes are
not reverted. Repository, project and Application setup and the first sync are
manual. When a new chart is published, update `targetRevision` and all three
image tags before syncing again.

## Teardown

1. In ArgoCD, delete the `sausage-store-s15849725` Application. Because `prune`
   is disabled, verify the namespace and delete any leftover workloads, Services
   and PVCs manually if they are no longer needed.
2. In GitLab, run a pipeline with `OPERATION=terraform` and start the manual
   `destroy` job. It runs `terraform destroy -auto-approve`; check its log even
   though the job is `allow_failure: true`.
3. Optionally remove the published chart from Nexus and the images from Docker
   Hub. They are not removed by Terraform.
4. Never commit Terraform state, the service-account key, SSH private keys,
   Vault tokens or downloaded kubeconfig files.

## Local validation

Run these from the repository root. They need no cloud credentials:

```bash
terraform fmt -check -recursive infra
terraform -chdir=infra init -backend=false
terraform -chdir=infra validate

ansible-lint ansible/
ansible-playbook -i ansible/inventory/vm.yml ansible/vault-playbook.yml --syntax-check

helm lint sausage-store-chart \
  --set global.vault.host=127.0.0.1 \
  --set global.vault.vaultToken=placeholder
helm template sausage-store sausage-store-chart \
  --set global.vault.host=127.0.0.1 \
  --set global.vault.vaultToken=placeholder \
  > "${TMPDIR:-/tmp}/sausage-store-rendered.yaml"

yamllint .

(cd infra/test && go vet ./...)
(cd infra/test && go test -run '^$' ./...)
```

`go test -run '^$'` only compiles the Terratest package; it does not contact
Yandex Cloud. `.yamllint` keeps parser/syntax checks enabled for plain YAML and
excludes Go-templated Helm chart templates, which are validated by
`helm lint`/`helm template` instead.

Live Terraform, Terratest, Ansible, registry and ArgoCD checks require the
course accounts and credentials; run them in CI or in the prepared course
environment. The commands above are the local checks.

See [docs/submission-checklist.md](docs/submission-checklist.md) for the
course-to-file mapping.

## Security notes

- `.gitignore` excludes `.env`, `.github`, `authorized_key.json`,
  `infra/authorized_key.json`, Terraform state (`*.tfstate*`) and
  `infra/.terraform*` (except the lock file). Keep it that way; use CI variables
  and placeholders.
- Terraform state can contain sensitive values. It lives in the GitLab HTTP
  backend with locking, not in git. Restrict access to the project.
- Vault dev mode is intentionally simple for the course: in-memory storage, no
  TLS and a root token in the container log. Treat the token as a secret, do
  not print container logs in CI, and never commit it. For production, use a
  persistent, TLS-enabled Vault with non-root auth.
- The course security group allows SSH and Vault from `0.0.0.0/0` because the
  VM addresses are dynamic. Restrict the CIDR ranges outside this exercise.
- `sausage-store-chart/values.yaml` contains starter placeholders such as
  `someToken` and sandbox database passwords. The course deployment overrides the
  image tags, Vault host/token and ingress in ArgoCD values; database defaults
  remain for the sandbox. Never put production secrets in git; use ArgoCD values
  and immutable image SHA tags.
- Use masked CI variables for `AUTHORIZED_KEY`, `SSH_PRIVATE_KEY`,
  `DOCKERHUB_TOKEN`, `NEXUS_PASSWORD`, `VAULT_TOKEN` and fallback
  `TF_HTTP_PASSWORD`.

## Application development (local)

### Backend

Install Java 16 and Maven, then run:

```bash
cd backend
mvn package
cd target
java -jar sausage-store-0.0.1-SNAPSHOT.jar
```

### Frontend

Install NodeJS and npm, then run:

```bash
cd frontend
npm install
npm run build
npm install -g http-server
sudo http-server ./dist/frontend/ -p 80 --proxy http://localhost:8080
```

Open <http://localhost>.

## Submission

The repository is published at
<https://github.com/keepylc/sausage-store-3sem> and the ArgoCD Application is
<https://argocd.infra.students-projects.ru/applications/sausage-store-s15849725>.
Submit these two links. The repository contains this README,
`.gitlab-ci.yml`, `infra/`, `ansible/`, `sausage-store-chart/`, `docs/argocd/`
and [docs/submission-checklist.md](docs/submission-checklist.md) with the exact
course-to-file mapping and current values.
