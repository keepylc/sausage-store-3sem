# Submission checklist — Sausage Store

Course: «Infrastructure as Code и системы управления конфигурацией»
(Yandex Practicum × ITMO, 3rd semester). This file maps the course checklist to
concrete files and commands. The public runbook is
[../README.md](../README.md).

## 1. Submission links

The course requires **one public GitHub repository** containing all three parts
and the **ArgoCD Application link** in addition to the repository link.

| Item | Value to submit | Requirement |
| --- | --- | --- |
| Public GitHub repository | `https://github.com/keepylc/sausage-store-3sem` | Repository is public and contains `.gitlab-ci.yml`, `infra/`, `ansible/`, `sausage-store-chart/`, `docs/argocd/`, this checklist and the README. |
| ArgoCD Application | `https://argocd.infra.students-projects.ru/applications/sausage-store-s15849725` | Open the Application in the course ArgoCD, copy the browser URL, and submit it together with the GitHub link. The Application must show **Healthy** and **Synced**. |

The Application is deployed and currently shows **Healthy** and **Synced**; the
ingress `https://s15849725.2sem.students-projects.ru` returns the frontend and
`/api/products` returns product data.

## 2. Values to prepare before running the pipelines

| Placeholder | Source |
| --- | --- |
| `<github-login>` | `keepylc` — GitHub account that owns the public `sausage-store-3sem` repository. |
| `<gitlab-login>` | `s15849725` — course GitLab login; also the ArgoCD project name. |
| `<namespace-from-activation>` | `ep-namespace-1ba945ed6f7d40bf80740697-g1` — issued at <https://infra.education-services.ru/activate/devops-magistracy-project-3sem>; matches the ArgoCD project destinations (`ep-namespace-*`). |
| `<nexus-helm-repo>` | `s15849725-helm` — hosted Helm repository in Nexus. |
| `<dockerhub-username>` | `keepylc` — Docker Hub namespace used as `DOCKERHUB_USERNAME`. |
| `<dev-vm-ip>` | `89.169.141.226` — `vm_dev_external_ip` Terraform output. |
| `<vault-token>` | Root token from `docker logs vault`; stored in ArgoCD/masked CI variables, never in git. |
| `1.0.<pipeline-iid>` | Chart version produced by `package-helm-chart` (`CI_PIPELINE_IID`); current deployment uses `1.0.28`. |
| `<git-sha>` | `CI_COMMIT_SHORT_SHA` built by `build-and-push-images`; current deployment uses `cba86c42`. |
| `<postgres-password>`, `<mongo-root-password>`, `<mongo-reports-password>` | Set in ArgoCD values; the report URI and Vault's `spring.data.mongodb.uri` match. |

## 3. Required repository layout

- `.gitlab-ci.yml`, `.yamllint`, `.gitignore`, `LICENSE`, `README.md`.
- `infra/`: `provider.tf`, `variables.tf`, `terraform.tfvars`, `vpc.tf`,
  `vm-dev.tf`, `vm-prod.tf`, `.checkov.yml`,
  `custom_policies/ensure_yandex_instance_has_labels.yml`,
  `test/vm_avalability_test.go`, `test/vm_prod_sg_check_test.go`.
- `ansible/`: inventory, `docker` and `vault` roles, playbook, requirements and
  lint config.
- `sausage-store-chart/`: umbrella chart and subcharts.
- `docs/argocd/application.yaml`, `docs/argocd/README.md`,
  `docs/submission-checklist.md`.

## 4. Course requirement mapping

| Requirement | Evidence | Verification |
| --- | --- | --- |
| VPC, subnet, prod security group (22/8200 ingress, all egress) | `infra/vpc.tf` | `terraform -chdir=infra validate`; Checkov in CI. |
| VMs `vm-dev` and `vm-prod`, Ubuntu 22.04, labels, SSH metadata | `infra/vm-dev.tf`, `infra/vm-prod.tf` | Terratest after `apply`. |
| GitLab HTTP state with locking, no state in git | `infra/provider.tf`, `.gitlab-ci.yml`, `.gitignore` | Inspect `TF_HTTP_*` exports; `git status`. |
| Checkov before deploy (non-blocking), automatic `plan`/`apply`, blocking Terratest, manual-only `destroy` | `.gitlab-ci.yml`, `infra/.checkov.yml`, `infra/custom_policies/`, `infra/test/*.go` | `OPERATION=terraform` pipeline in course GitLab; local Terratest is compile-only. |
| Separate `docker` and `vault` roles; inventory uses `DEV_VM_IP`, `ubuntu`, `SSH_PRIVATE_KEY`; `ansible-deploy` runs syntax check then playbook | `ansible/` | `ansible-lint ansible/`; `ansible-playbook ... --syntax-check`; live run in course GitLab. |
| Manual `vault status` and `vault kv put kv/sausage-store ...`; Vault reachable on `http://<dev-vm-ip>:8200` | [../README.md](../README.md#manual-vault-setup-on-the-dev-vm), `ansible/roles/vault/`, `infra/vpc.tf` | `vault kv get`, `curl http://<dev-vm-ip>:8200/v1/sys/health` after deploy. |
| `OPERATION=k8s` builds/pushes three images with SHA and `latest` | `.gitlab-ci.yml` (`build-and-push-images`) | Run in course GitLab. |
| Manual Helm package `1.0.$CI_PIPELINE_IID` and upload to Nexus | `.gitlab-ci.yml` (`package-helm-chart`) | Run in course GitLab; `helm lint`/`helm template` locally. |
| Chart uses `repository:tag` for all three applications, Vault host/port/token, requests/limits, VPA off by default; report HPA disabled by default because the cluster has no metrics-server (`maxReplicas: 3` when enabled) | `sausage-store-chart/values.yaml`, `sausage-store-chart/charts/*/templates/` | `helm lint`, `helm template`; inspect rendered resources. |
| ArgoCD Application with Nexus source, namespace, auto-sync without prune/self-heal; manual UI setup | `docs/argocd/application.yaml`, `docs/argocd/README.md` | `yamllint docs/argocd/application.yaml`; create and sync in course ArgoCD. |
| Public GitHub repository link and ArgoCD Application link | Section 1 above | Submit both links. |

## 5. Local validation

Validation date: **2026-12-15**. Local formatting, validation, lint, Helm
rendering, YAML and Terratest compile checks pass. Live cloud, registry,
Ansible and ArgoCD checks require the course environment and are not run
locally. Commands are in
[../README.md](../README.md#local-validation).

## 6. Secret / artifact check

Run before every commit and before submission:

```bash
git status --short
git ls-files | grep -E '(^|/)(\.env|authorized_key\.json|.*\.tfstate.*|.*\.tgz|id_rsa.*)$' || true
```

The second command must print nothing. Expected local-only artifacts such as
`infra/.terraform/` and `infra/authorized_key.json` are ignored; the Terraform
provider lock file `infra/.terraform.lock.hcl` is tracked.