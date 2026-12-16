# Kubernetes Manifests with Prompt Engineering

A portfolio of English prompts that generate and analyze Kubernetes manifests with
[kubectl-ai](https://github.com/gke-labs/kubectl-ai). The prompts recreate, and fix where needed, the manifests from
[den-vasyliev/go-demo-app/yaml](https://github.com/den-vasyliev/go-demo-app/tree/master/yaml).
They follow the principles of Google's [Prompt Engineering whitepaper](https://www.kaggle.com/whitepaper-prompt-engineering).

**Tooling:** kubectl-ai v0.0.31 · LLM provider `gemini` · model `gemini-pro-latest` (paid tier)

## Generation prompts

Each prompt below is sent after the shared [system prompt](#system-prompt).
The resulting manifest is in the `yaml/` directory.

| NAME | PROMPT | DESCRIPTION | EXAMPLE |
|------|--------|-------------|---------|
| **app** | Create a Pod manifest (apiVersion v1) named `app` with labels `app: demo` and `run: demo`. It has one container named `app` that runs the image `gcr.io/k8s-k3s/demo:v1.0.0` and exposes TCP containerPort 8000 named `http`. | Baseline: the smallest valid Pod with labels and a named port. Shows a role prompt plus a precise specification of every field. | [yaml/app.yaml](yaml/app.yaml) |
| **app-livenessProbe** | Create a Pod manifest named `app-livenessprobe` in namespace `demo`. It has one container named `app` that runs the image `gcr.io/smartcity-gl/demo:v1.0.1` and exposes TCP containerPort 8000 named `http`. Add an HTTP GET liveness probe on path `/` that references the port by its name `http`, with initialDelaySeconds 5, timeoutSeconds 1, periodSeconds 10 and failureThreshold 3. | Liveness probe that restarts a hung container. Fixes the original, where the probe used port 8000 but the container exposed 8080, by referring to the port by name. | [yaml/app-livenessProbe.yaml](yaml/app-livenessProbe.yaml) |
| **app-readinessProbe** | Create a Pod manifest named `app-readinessprobe`. It has one container named `app` that runs the image `gcr.io/smartcity-gl/harmonic:v2.0.2` and exposes TCP containerPort 8000 named `http`. Add two HTTP GET probes on the port named `http`: a liveness probe on path `/` with initialDelaySeconds 5, timeoutSeconds 1, periodSeconds 10, failureThreshold 3; and a readiness probe on path `/ready` with initialDelaySeconds 0, periodSeconds 2, failureThreshold 3, successThreshold 1. | Liveness and readiness probes together: the readiness probe keeps the Pod out of Service endpoints until the app answers on /ready. | [yaml/app-readinessProbe.yaml](yaml/app-readinessProbe.yaml) |
| **app-volumeMounts** | Create a Pod manifest named `app-volume`. It has one container named `app` that runs the image `gcr.io/kuar-demo/kuard-amd64:1` and exposes TCP containerPort 8080 named `http`. Add an HTTP GET liveness probe on `/healthy` (initialDelaySeconds 5, timeoutSeconds 1, periodSeconds 10, failureThreshold 3) and an HTTP GET readiness probe on `/ready` (initialDelaySeconds 0, periodSeconds 2, failureThreshold 3, successThreshold 1), both on the port named `http`. Declare a volume named `data` of type hostPath with path `/var/lib/app` and type `DirectoryOrCreate`, and mount it into the container at `/data`. | Persistent data on the node through a hostPath volume and volumeMounts. Adds `type: DirectoryOrCreate` so the Pod does not fail when the directory is missing. | [yaml/app-volumeMounts.yaml](yaml/app-volumeMounts.yaml) |
| **app-cronjob** | Create a CronJob manifest (apiVersion batch/v1) named `app-cronjob` that runs on the schedule `*/5 * * * *`. Set concurrencyPolicy to Forbid, successfulJobsHistoryLimit to 3 and failedJobsHistoryLimit to 1. The Pod template has one container named `hello` that runs the image `bash:5.2` with the command `echo` and the argument `Hello world`, and restartPolicy OnFailure. | Scheduled task every 5 minutes. Migrates the original from `batch/v1beta1` (removed in Kubernetes 1.25) to `batch/v1`, pins the image tag and limits job history. | [yaml/app-cronjob.yaml](yaml/app-cronjob.yaml) |
| **app-job** | Create a Job manifest (apiVersion batch/v1) named `app-job` with backoffLimit 0 and Pod restartPolicy Never. Declare two volumes: `data-input` backed by a PersistentVolumeClaim named `glow-data-disk-200`, and `data-output` of type emptyDir. Add an init container named `init` that runs the image `google/cloud-sdk:275.0.0-alpine` with the command `/bin/sh -c "gsutil -m rsync -dr gs://glow-sportradar/ /data/input"` and mounts `data-input` at `/data/input`. Add a main container named `processor` that runs the image `glowtools/soccer:latest-4e4254a` with the command `/bin/sh -c "ls -l /data/input"`, mounts `data-input` at `/data/input` and `data-output` at `/data/output`, and has lifecycle hooks: postStart runs `/bin/sh -c "echo Start from the postStart handler > /data/input/message"` and preStop runs `/bin/sh -c "echo Stop from the preStop handler > /data/output/message"`. | One-off batch processing: an init container syncs data from GCS, then the processor runs, with postStart/preStop hooks. Replaces the deprecated in-tree `gcePersistentDisk` with a PersistentVolumeClaim. | [yaml/app-job.yaml](yaml/app-job.yaml) |
| **app-multicontainer** | Create a Pod manifest named `app-two-containers` with an emptyDir volume named `html`. The first container is named `1st`, runs the image `nginx:1.27` and mounts `html` at `/usr/share/nginx/html`. The second container is named `2nd`, runs the image `debian:12-slim`, mounts `html` at `/html` and runs the command `/bin/sh -c` with the argument `while true; do date >> /html/index.html; sleep 1; done`. | Sidecar pattern: two containers in one Pod share an emptyDir. One writes the page, nginx serves it. Image tags are pinned instead of `latest`. | [yaml/app-multicontainer.yaml](yaml/app-multicontainer.yaml) |
| **app-resources** | Create a Pod manifest named `app-resource`. It has one container named `app` that runs the image `gcr.io/kuar-demo/kuard-amd64:1` and exposes TCP containerPort 8080 named `http`. Add an HTTP GET liveness probe on `/healthy` (initialDelaySeconds 5, timeoutSeconds 1, periodSeconds 10, failureThreshold 3) and an HTTP GET readiness probe on `/ready` (initialDelaySeconds 0, periodSeconds 2, failureThreshold 3, successThreshold 1), both on the port named `http`. Set resource requests to cpu `100m` and memory `128Mi`, and limits to cpu `1000m` and memory `256Mi`. | Requests and limits for CPU and memory: the scheduler places the Pod by requests, the kubelet throttles CPU and OOM-kills on memory above the limits (Burstable QoS). | [yaml/app-resources.yaml](yaml/app-resources.yaml) |
| **app-secret** | Create a Secret manifest (apiVersion v1, type Opaque) named `mysecret1` that uses stringData with the keys `username: demo-user` and `password: change-me`. | The Secret consumed by app-secret-env. Uses stringData so the values stay readable; the demo values are placeholders, real secrets do not belong in Git. | [yaml/app-secret.yaml](yaml/app-secret.yaml) |
| **app-secret-env** | Create a Pod manifest named `app-secret-env` with restartPolicy Never and one container named `mycontainer` that runs the image `redis:7.4`. The container gets the environment variable `SECRET_USERNAME` from key `username` and `SECRET_PASSWORD` from key `password` of the existing Secret `mysecret1`, using secretKeyRef. | Passing secrets to a container through environment variables with secretKeyRef. Apply [yaml/app-secret.yaml](yaml/app-secret.yaml) first. | [yaml/app-secret-env.yaml](yaml/app-secret-env.yaml) |
| **app-ingress** | Create an Ingress manifest (apiVersion networking.k8s.io/v1) named `app-ingress` with ingressClassName `nginx`. Add one rule for the host `demo.example.com` with two paths of pathType Prefix: `/api` routes to the Service `app-api` on port 8080, and `/` routes to the Service `app` on port 8000. Add a TLS section for the host `demo.example.com` that uses the Secret `demo-tls`. | External HTTP(S) access: host and path routing to two Services with TLS. Used as the input for the Gateway API migration below. | [yaml/app-ingress.yaml](yaml/app-ingress.yaml) |

## System prompt

Sent before every generation prompt ([prompts/_system.txt](prompts/_system.txt)):

> You are a senior Kubernetes platform engineer. Generate exactly one Kubernetes manifest for the task below. Rules: 1) Output only the manifest inside one ```yaml code block, with no comments in the YAML and no text before or after the block. 2) Use only stable API versions supported by Kubernetes 1.30 or newer. 3) Use exactly the names, images, ports, paths and values given in the task. 4) Do not add fields that the task does not ask for. 5) Do not run kubectl and do not change the cluster: only print the manifest.

## Analysis prompts

Prompts for reviewing and improving existing manifests. Replace `<paste YAML>` with the file content.

| NAME | PROMPT | DESCRIPTION |
|------|--------|-------------|
| **review** | You are a Kubernetes security and reliability reviewer. Review the manifest below. List every problem as a Markdown table with the columns Severity (high, medium, low), Field, Problem and Fix. Check deprecated API versions, mismatched ports between probes and containers, missing resource requests and limits, images without a pinned tag, missing securityContext and hard-coded secrets. Do not rewrite the whole manifest. Manifest: <paste YAML> | Audit of an existing manifest. The fixed table format makes reviews comparable between files. |
| **explain** | Explain the manifest below to a junior engineer in at most 8 bullet points: what the workload does, how Kubernetes will schedule and restart it, and what happens when each probe or hook fails. Manifest: <paste YAML> | Onboarding and documentation: a short, bounded explanation of a manifest. |
| **harden** | Take the manifest below and return only the YAML of a hardened version: add a securityContext with runAsNonRoot true, allowPrivilegeEscalation false, readOnlyRootFilesystem true and drop ALL capabilities; add resource requests and limits if they are missing; keep every other field unchanged. Manifest: <paste YAML> | Step-back after generation: turns a working manifest into a production-ready one without changing its behavior. |

## Bonus: migrating Ingress to Gateway API

[yaml/app-ingress.yaml](yaml/app-ingress.yaml) was converted with
[ingress2gateway](https://github.com/kubernetes-sigs/ingress2gateway) v1.2.0:

```bash
go install github.com/kubernetes-sigs/ingress2gateway@v1.2.0   # the sigs.k8s.io path no longer installs: go.mod declares the github.com path
ingress2gateway print --input-file yaml/app-ingress.yaml --providers ingress-nginx > yaml/app-gateway.yaml
```

Result: [yaml/app-gateway.yaml](yaml/app-gateway.yaml)

| Ingress field | Gateway API result |
|---------------|--------------------|
| `ingressClassName: nginx` | `Gateway` `nginx` with `gatewayClassName: nginx` |
| `tls` (host `demo.example.com`, Secret `demo-tls`) | Gateway listeners: HTTP on 80 and HTTPS on 443 with `certificateRefs: demo-tls` |
| `rules[].host` + `paths` | `HTTPRoute` `app-ingress-demo-example-com`: `hostnames` + two `PathPrefix` rules with `backendRefs`, attached to the HTTPS listener via `parentRefs.sectionName` |
| implicit ingress-nginx behavior: redirect HTTP to HTTPS when TLS is set | a second `HTTPRoute` on port 80 with an explicit `RequestRedirect` filter (`scheme: https`, `308`) |

**What is the key difference between Ingress and HTTPRoute?**
An Ingress mixes infrastructure and routing in one object: the controller class, TLS and listeners sit next to the paths,
and anything beyond host/path matching lives in controller-specific annotations.
An HTTPRoute contains only routing and attaches to a Gateway through `parentRefs`.
Its features are part of the standard API and portable between implementations: matching by headers, query parameters and method,
filters (redirects, rewrites, header changes), weighted traffic splitting between backends, and cross-namespace references.
The conversion shows it: the HTTP to HTTPS redirect, hidden ingress-nginx default behavior, became an explicit rule.

**Who should manage the Gateway, and who the HTTPRoute, and why?**
Gateway API is role-oriented. The infrastructure provider supplies the `GatewayClass`.
The platform or cluster operations team owns the `Gateway`: ports, protocols, TLS certificates, the load balancer
and which namespaces may attach routes (`allowedRoutes`).
Application developers own `HTTPRoute`s in their own namespaces and change routing for their services on their own.
This separation maps to RBAC: one shared and secured entry point is managed centrally,
teams cannot break each other's listeners or certificates, and developers do not have to wait for the platform team to change a route.

## Prompt engineering techniques used

| Technique (whitepaper) | How it is applied |
|------------------------|-------------------|
| System and role prompting | A shared system prompt sets the role (senior platform engineer) and the rules for every request. |
| Be specific about the output | Every prompt names the kind, apiVersion, names, images, ports and values, so the model has nothing to guess. |
| Output format constraints | "Only the manifest in one yaml code block, no text around it" makes the answer machine-extractable into a file. |
| Instructions over constraints | Prompts say what to do ("reference the port by its name `http`") instead of only what to avoid. |
| Fixing the source | Known defects of the originals are fixed in the prompt: removed `batch/v1beta1`, probe and port mismatch, deprecated `gcePersistentDisk`, `latest` and unpinned tags. |
| Structured analysis output | Review prompts require a fixed Markdown table, so results are easy to compare. |
| Document the attempts | Tool, provider and model are recorded above. Prompts are stored as files in [prompts/](prompts/). |

## Reproduce

```bash
export GEMINI_API_KEY=...            # https://aistudio.google.com/apikey
./generate.sh                        # writes yaml/<name>.yaml for every prompts/<name>.txt
kubectl apply --dry-run=server -f yaml/   # optional: validate against a cluster
```
