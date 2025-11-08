# Dependency Catalog

Complete catalog of available dependencies for applications.

## Databases

### PostgreSQL (via CNPG)

**Type**: Relational Database
**Provider**: CloudNative-PG
**Provisioning**: Crossplane Composition

**Sizes**:
- **Small**: 1 instance, 512Mi memory, 500m CPU, 5Gi storage
- **Medium**: 3 instances (HA), 1Gi memory, 1 CPU, 10Gi storage
- **Large**: 5 instances (HA), 2Gi memory, 2 CPU, 20Gi storage

**Features**:
- High availability with automated failover
- Automated backups to S3
- Point-in-time recovery
- Connection pooling with PgBouncer
- Monitoring with Prometheus
- Read replicas

**Usage**:
```yaml
apiVersion: database.krupnik.dev/v1alpha1
kind: PostgreSQLDatabase
metadata:
  name: my-app-db
spec:
  size: medium
  storageSize: 10Gi
  databaseName: myapp
  backup: true
```

**Connection**:
```yaml
# Read-write endpoint
host: my-app-db-rw.dbs.svc.cluster.local
port: 5432

# Read-only endpoint
host: my-app-db-ro.dbs.svc.cluster.local
port: 5432
```

**Cost**: ~$50-200/month depending on size and cloud provider

---

### Redis

**Type**: In-Memory Cache/Store
**Provider**: Redis OSS
**Provisioning**: Crossplane Composition

**Sizes**:
- **Small**: 256Mi memory, 250m CPU
- **Medium**: 512Mi memory, 500m CPU
- **Large**: 1Gi memory, 1 CPU

**Features**:
- High-performance caching
- Pub/sub messaging
- Optional persistence
- Cluster mode (if needed)
- Sentinel for HA

**Usage**:
```yaml
apiVersion: cache.krupnik.dev/v1alpha1
kind: RedisCache
metadata:
  name: my-app-cache
spec:
  size: small
  persistence: false
```

**Connection**:
```yaml
host: my-app-cache.dbs.svc.cluster.local
port: 6379
url: redis://my-app-cache.dbs.svc.cluster.local:6379
```

**Cost**: ~$20-80/month depending on size

---

### MongoDB

**Type**: Document Database
**Provider**: MongoDB Community Operator
**Provisioning**: Crossplane Composition

**Status**: Coming soon

---

### InfluxDB

**Type**: Time-Series Database
**Provider**: InfluxDB OSS
**Provisioning**: Kustomize

**Status**: Coming soon

---

## Feature Management

### Flagsmith

**Type**: Feature Flags & Remote Config
**Provider**: Flagsmith Open Source
**Provisioning**: Kustomize

**Features**:
- Feature flags with targeting rules
- Remote configuration
- A/B testing support
- Multi-environment management
- SDK support (Python, Rust, JS, Go, etc.)
- REST API
- Web dashboard

**Usage**:
```yaml
# In app-dependencies.yaml
featureFlags:
  enabled: true
  environment: production
```

**Deployment**:
```bash
kubectl apply -k kustomize/bases/flagsmith
```

**Access**:
- Web UI: `http://flagsmith.local` or `http://flagsmith.<ip>.nip.io`
- API: `http://flagsmith.apps.svc.cluster.local:8000/api/v1/`

**Integration**:
```python
# Python
from flagsmith import Flagsmith
flagsmith = Flagsmith(environment_key="<key>")
flags = flagsmith.get_environment_flags()
```

```rust
// Rust
use flagsmith::{Flagsmith, FlagsmithOptions};
let flagsmith = Flagsmith::new("<key>", FlagsmithOptions::default());
```

**Cost**: Free (self-hosted)

---

### OpenFeature

**Type**: Feature Flag SDK Abstraction
**Provider**: OpenFeature
**Provisioning**: SDK integration

**Features**:
- Vendor-agnostic feature flag API
- Provider support (Flagsmith, LaunchDarkly, etc.)
- Hooks for observability
- Consistent API across languages

**Usage**:
```python
from openfeature import api
from openfeature.contrib.provider.flagsmith import FlagsmithProvider

api.set_provider(FlagsmithProvider())
client = api.get_client()

if client.get_boolean_value("new-feature", False):
    # New feature code
```

**Cost**: Free (SDK)

---

## Chaos Engineering

### Chaos Mesh

**Type**: Kubernetes-Native Chaos Engineering
**Provider**: Chaos Mesh
**Provisioning**: Kustomize + Helm

**Features**:
- Pod chaos (failure, kill, container kill)
- Network chaos (latency, loss, partition, bandwidth)
- Stress chaos (CPU, memory)
- IO chaos (delay, errno, mixed)
- Time chaos (clock skew)
- Kernel chaos (system calls)
- Scheduled experiments
- Web dashboard

**Experiment Types**:

#### Pod Failure
```yaml
apiVersion: chaos-mesh.org/v1alpha1
kind: PodChaos
metadata:
  name: pod-failure
spec:
  action: pod-failure
  mode: one
  duration: "30s"
  selector:
    namespaces: [apps]
    labelSelectors:
      app: my-app
```

#### Network Latency
```yaml
apiVersion: chaos-mesh.org/v1alpha1
kind: NetworkChaos
metadata:
  name: network-latency
spec:
  action: delay
  mode: one
  selector:
    namespaces: [apps]
    labelSelectors:
      app: my-app
  delay:
    latency: "100ms"
  duration: "1m"
```

#### CPU Stress
```yaml
apiVersion: chaos-mesh.org/v1alpha1
kind: StressChaos
metadata:
  name: cpu-stress
spec:
  mode: one
  selector:
    namespaces: [apps]
    labelSelectors:
      app: my-app
  stressors:
    cpu:
      workers: 2
      load: 80
  duration: "2m"
```

**Access**:
- Dashboard: `http://localhost:2333` (port-forward)

**Best Practices**:
- Start with short durations (30s-1m)
- Test in non-production first
- Use label selectors to target specific pods
- Monitor application during experiments
- Document experiment results

**Cost**: Free (self-hosted)

---

## Ingress & Networking

### Istio Service Mesh

**Type**: Service Mesh
**Provider**: Istio (Ambient Mode)
**Provisioning**: Via gitops-v2

**Features**:
- Traffic management (routing, retries, timeouts)
- Security (mTLS, authorization policies)
- Observability (metrics, logs, traces)
- Gateway API support
- Sidecarless architecture (ambient mode)

**Usage**:
```yaml
apiVersion: networking.istio.io/v1beta1
kind: Gateway
metadata:
  name: my-app-gateway
spec:
  selector:
    istio: ingressgateway
  servers:
    - port:
        number: 80
        name: http
        protocol: HTTP
      hosts:
        - "my-app.example.com"
---
apiVersion: networking.istio.io/v1beta1
kind: VirtualService
metadata:
  name: my-app
spec:
  hosts:
    - "my-app.example.com"
  gateways:
    - my-app-gateway
  http:
    - route:
        - destination:
            host: my-app.apps.svc.cluster.local
            port:
              number: 8080
```

**Cost**: Free (self-hosted)

---

### cert-manager

**Type**: TLS Certificate Management
**Provider**: cert-manager
**Provisioning**: Via gitops-v2

**Features**:
- Automated certificate issuance
- Let's Encrypt integration
- Certificate renewal
- Multiple issuer support

**Cost**: Free (self-hosted)

---

## Observability

### Prometheus

**Type**: Metrics Collection
**Provider**: Prometheus
**Provisioning**: Kustomize

**Features**:
- Time-series metrics storage
- PromQL query language
- Alerting with Alertmanager
- Service discovery
- Extensive exporter ecosystem

**Usage**:
```yaml
# Add annotations to your pods
annotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "8080"
  prometheus.io/path: "/metrics"
```

**Access**:
- Prometheus UI: `http://localhost:9090`

**Cost**: Free (self-hosted)

---

### Grafana

**Type**: Visualization & Dashboards
**Provider**: Grafana
**Provisioning**: Kustomize

**Features**:
- Rich visualization library
- Multiple data source support
- Alerting
- Dashboard sharing
- Explore mode

**Access**:
- Grafana UI: `http://localhost:3000`
- Default: Anonymous access enabled (local dev)

**Cost**: Free (self-hosted)

---

### Loki

**Type**: Log Aggregation
**Provider**: Grafana Loki
**Provisioning**: Kustomize

**Status**: Coming soon

---

### Tempo

**Type**: Distributed Tracing
**Provider**: Grafana Tempo
**Provisioning**: Kustomize

**Status**: Coming soon

---

### OpenTelemetry

**Type**: Observability Framework
**Provider**: OpenTelemetry
**Provisioning**: SDK integration

**Status**: Coming soon

---

## Storage

### MinIO

**Type**: S3-Compatible Object Storage
**Provider**: MinIO
**Provisioning**: Via gitops-v2

**Features**:
- S3-compatible API
- Multi-tenant
- Encryption at rest
- Versioning
- Lifecycle policies

**Cost**: Free (self-hosted), storage costs apply

---

### Velero

**Type**: Backup & Disaster Recovery
**Provider**: Velero
**Provisioning**: Via gitops-v2

**Features**:
- Cluster backup and restore
- Namespace migration
- Disaster recovery
- Schedule-based backups

**Cost**: Free (self-hosted), storage costs apply

---

## CI/CD

### Argo Workflows

**Type**: Workflow Orchestration
**Provider**: Argo Workflows
**Provisioning**: Via gitops-v2

**Features**:
- DAG-based workflows
- Parallel execution
- Artifact management
- Cron workflows

**Cost**: Free (self-hosted)

---

### Argo Events

**Type**: Event-Driven Automation
**Provider**: Argo Events
**Provisioning**: Via gitops-v2

**Cost**: Free (self-hosted)

---

### Argo Rollouts

**Type**: Progressive Delivery
**Provider**: Argo Rollouts
**Provisioning**: Via gitops-v2

**Features**:
- Blue/green deployments
- Canary deployments
- Analysis and progressive automation

**Cost**: Free (self-hosted)

---

## Security

### External Secrets

**Type**: Secret Management
**Provider**: External Secrets Operator
**Provisioning**: Via gitops-v2

**Features**:
- Sync secrets from external stores
- GCP Secret Manager, AWS Secrets Manager support
- Automatic rotation
- ClusterSecretStore for shared config

**Cost**: Free (operator), cloud provider costs apply

---

### Kyverno

**Type**: Policy Engine
**Provider**: Kyverno
**Provisioning**: Via gitops-v2

**Features**:
- Policy enforcement
- Resource validation
- Resource generation
- Image verification

**Cost**: Free (self-hosted)

---

### Trivy

**Type**: Vulnerability Scanner
**Provider**: Aqua Trivy
**Provisioning**: Via gitops-v2 or CI/CD

**Cost**: Free (OSS)

---

## Summary Table

| Category | Dependency | Type | Provisioning | Cost | Status |
|----------|------------|------|--------------|------|--------|
| Database | PostgreSQL | CNPG | Crossplane | $50-200/mo | ✅ Ready |
| Database | Redis | Redis | Crossplane | $20-80/mo | ✅ Ready |
| Database | MongoDB | MongoDB | Crossplane | TBD | 🚧 Coming |
| Database | InfluxDB | InfluxDB | Kustomize | TBD | 🚧 Coming |
| Feature Flags | Flagsmith | Feature Flags | Kustomize | Free | ✅ Ready |
| Feature Flags | OpenFeature | SDK | Integration | Free | ✅ Ready |
| Chaos | Chaos Mesh | Chaos Eng | Kustomize | Free | ✅ Ready |
| Ingress | Istio | Service Mesh | GitOps | Free | ✅ Ready |
| Ingress | cert-manager | TLS Certs | GitOps | Free | ✅ Ready |
| Observability | Prometheus | Metrics | Kustomize | Free | ✅ Ready |
| Observability | Grafana | Dashboards | Kustomize | Free | ✅ Ready |
| Observability | Loki | Logs | Kustomize | Free | 🚧 Coming |
| Observability | Tempo | Traces | Kustomize | Free | 🚧 Coming |
| Storage | MinIO | Object Storage | GitOps | Free + Storage | ✅ Ready |
| Storage | Velero | Backup | GitOps | Free + Storage | ✅ Ready |
| CI/CD | Argo Workflows | Workflows | GitOps | Free | ✅ Ready |
| CI/CD | Argo Events | Events | GitOps | Free | ✅ Ready |
| CI/CD | Argo Rollouts | Rollouts | GitOps | Free | ✅ Ready |
| Security | External Secrets | Secrets | GitOps | Free + Cloud | ✅ Ready |
| Security | Kyverno | Policy | GitOps | Free | ✅ Ready |
| Security | Trivy | Scanning | CI/CD | Free | ✅ Ready |

**Legend**:
- ✅ Ready: Production-ready
- 🚧 Coming: Under development
- 💡 Planned: Future enhancement
