# ArgoCD deployment

Deploy the Helm chart published by the `OPERATION=k8s` pipeline. Start only
after `build-and-push-images` has succeeded and the manual
`package-helm-chart` job has uploaded the chart to Nexus.

All values in angle brackets in `application.yaml` are placeholders. Replace
them before creating the Application; never commit the resulting file with
real tokens or passwords.

## Values to fill in

The chart version is `1.0.<pipeline-iid>`, where `<pipeline-iid>` is the numeric
`CI_PIPELINE_IID` of the pipeline that ran `package-helm-chart`. The namespace is
`ep-namespace-1ba945ed6f7d40bf80740697-g1` (the value issued at
<https://infra.education-services.ru/activate/devops-magistracy-project-3sem>);
it matches the ArgoCD project destinations (`ep-namespace-*`). Use the
immutable `CI_COMMIT_SHORT_SHA` image tags built by the pipeline, not `latest`.

The ingress host is exactly `s15849725.2sem.students-projects.ru`; the
chart keeps class `nginx` and TLS secret
`2sem-students-projects-wildcard-secret`.

## ArgoCD UI

1. Open **Settings → Repositories → Connect Repo**.
2. Set **Type** to `HELM`, **Name** to `sausage-store-nexus`, and **URL** to:

   ```text
   https://nexus.infra.students-projects.ru/repository/s15849725-helm/
   ```

   Enter the Nexus username and password (`NEXUS_USER` and `NEXUS_PASSWORD`),
   then click **Connect**. Keep the trailing slash in the repository URL.
3. Open **Settings → Projects → `s15849725`** and verify the project allows:
   - the repository URL above in **Source Repositories** (currently `*`);
   - destination server `https://kubernetes.default.svc` and the namespace
     `ep-namespace-1ba945ed6f7d40bf80740697-g1` in **Destinations** (currently
     `ep-namespace-*`).
   No edits are needed if these values are already present.
4. Open **Applications → New App** and fill in:
   - **Application Name:** `sausage-store-s15849725` (unique student name; other students also deploy `sausage-store`);
   - **Project:** `s15849725`;
   - **Repository URL:** the Nexus URL from step 2;
   - **Chart:** `sausage-store`;
   - **Version:** `1.0.<pipeline-iid>`;
   - **Helm values:** paste the contents of `spec.source.helm.values` from
     `application.yaml` after replacing all placeholders;
   - **Cluster URL:** `https://kubernetes.default.svc`;
   - **Namespace:** `ep-namespace-1ba945ed6f7d40bf80740697-g1`.

   Alternatively, open **Edit as YAML**, paste the complete
   `application.yaml`, replace every placeholder, and create it.
5. Click **Create**, then **Sync → Synchronize**. `application.yaml` enables
   auto-sync with `prune: false` and `selfHeal: false`: later chart revisions
   sync automatically, but resources removed from the chart are kept and
   manual cluster changes are not reverted. The initial setup and this first
   sync are manual.
6. Wait until the Application reports **Healthy** and **Sync OK**. Open the
   ingress URL and verify the frontend; then check the backend and
   backend-report workloads and logs.

If the chart is published again, use the new `1.0.<pipeline-iid>` as both the
Application version and `targetRevision`, and update the three image tags to
the new `<git-sha>` before syncing.
