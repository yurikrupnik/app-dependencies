# App Dependencies

Centralized dependency management for application infrastructure including databases, feature flags, chaos engineering, ingress, observability, and more.

## Philosophy

**Dependencies as Code**: All application dependencies are declared, versioned, and managed through GitOps.

**Environment Parity**: Local (Tilt), staging, and production use the same dependency definitions with different overlays.

**Self-Service**: Developers can provision dependencies by creating Crossplane claims.

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                  Application Code                        │
│                  (playground/lili5)                      │
└────────────────────────┬────────────────────────────────┘
                         │
                         │ declares dependencies
                         │
┌────────────────────────▼────────────────────────────────┐
│              Dependency Manifest                         │
│              (app-dependencies.yaml)                     │
└────────────────────────┬────────────────────────────────┘
                         │
         ┌───────────────┴───────────────┐
         │                               │
         ▼                               ▼
┌────────────────┐            ┌──────────────────┐
│ Crossplane     │            │ Kustomize Bases  │
│ Compositions   │            │ (Helm Charts)    │
│                │            │                  │
│ - Database     │            │ - Flagsmith      │
│ - Redis        │            │ - Chaos Mesh     │
│ - Storage      │            │ - Istio Gateway  │
└────────┬───────┘            └────────┬─────────┘
         │                             │
         └─────────────┬───────────────┘
                       │
                       ▼
              ┌────────────────┐
              │  Kubernetes    │
              │   Clusters     │
              └────────────────┘
```

## Dependency Categories

### 1. Databases
- **PostgreSQL** (via CNPG): Multi-tenant shared cluster
- **Redis**: Cache and session store
- **MongoDB**: Document store
- **InfluxDB**: Time-series data

### 2. Feature Management
- **Flagsmith**: Feature flags and remote config
- **OpenFeature**: Feature flag SDK abstraction

### 3. Chaos Engineering
- **Chaos Mesh**: Kubernetes-native chaos engineering
- Experiments: Pod failure, network latency, CPU stress

### 4. Ingress & Networking
- **Istio**: Service mesh with ambient mode
- **Gateway API**: Kubernetes-native ingress
- **cert-manager**: TLS certificate management

### 5. Observability
- **Prometheus**: Metrics collection
- **Grafana**: Visualization dashboards
- **Loki**: Log aggregation
- **Tempo**: Distributed tracing
- **OpenTelemetry**: Instrumentation

### 6. Storage
- **MinIO**: S3-compatible object storage
- **Velero**: Backup and disaster recovery

### 7. CI/CD
- **Argo Workflows**: Workflow orchestration
- **Argo Events**: Event-driven automation
- **Argo Rollouts**: Progressive delivery

### 8. Security
- **External Secrets**: Secret management
- **Kyverno**: Policy enforcement
- **Trivy**: Vulnerability scanning

## Usage

### Declare Dependencies in App

Create `app-dependencies.yaml` in your app directory:

```yaml
apiVersion: dependencies.krupnik.dev/v1alpha1
kind: AppDependencies
metadata:
  name: my-app
  namespace: apps
spec:
  databases:
    - name: my-app-db
      type: postgresql
      size: small
      backup: true

    - name: my-app-cache
      type: redis
      size: medium
      persistence: false

  featureFlags:
    enabled: true
    environment: production

  ingress:
    enabled: true
    host: my-app.example.com
    tls: true

  observability:
    metrics: true
    logs: true
    traces: true

  chaos:
    enabled: true
    experiments:
      - pod-failure
      - network-latency
```

### Provision with Crossplane

```bash
# Create database claim
kubectl apply -f crossplane/claims/postgresql-claim.yaml

# Check status
kubectl get composite
kubectl get claim
```

### Deploy with Kustomize

```bash
# Development
kubectl apply -k kustomize/overlays/dev

# Production
kubectl apply -k kustomize/overlays/prod
```

### Local Development with Tilt

```python
# In your app's Tiltfile
load('ext://app-dependencies', 'app_dependencies')

app_dependencies(
  databases=['postgresql', 'redis'],
  feature_flags=True,
  ingress=True,
  observability=True,
)
```

## Directory Structure

```
app-dependencies/
├── crossplane/
│   ├── compositions/           # Reusable infrastructure templates
│   │   ├── postgresql.yaml
│   │   ├── redis.yaml
│   │   ├── mongodb.yaml
│   │   └── storage.yaml
│   └── claims/                 # Resource requests
│       ├── examples/
│       └── templates/
├── kustomize/
│   ├── bases/                  # Base configurations
│   │   ├── flagsmith/
│   │   ├── chaos-mesh/
│   │   ├── istio-gateway/
│   │   └── observability/
│   └── overlays/               # Environment-specific
│       ├── dev/
│       ├── staging/
│       └── prod/
├── tilt/
│   ├── extensions/             # Tilt extensions
│   │   ├── database.star
│   │   ├── feature-flags.star
│   │   └── observability.star
│   └── examples/
├── docs/
│   ├── dependency-catalog.md
│   ├── provisioning-guide.md
│   └── troubleshooting.md
└── README.md
```

## Dependency Lifecycle

### 1. Local Development (Tilt)
```bash
# Start Tilt with dependencies
cd playground
tilt up

# Dependencies auto-provisioned:
# - PostgreSQL (single-node)
# - Redis (no persistence)
# - Flagsmith (dev mode)
# - Chaos Mesh (disabled by default)
# - Istio Gateway (localhost:8080)
```

### 2. Development Cluster (Kind)
```bash
# Create cluster with dependencies
k8so create --type local --name dev --workers 2

# Deploy dependencies via GitOps
k8so deploy --cluster dev --from ~/projects/gitops-v2
```

### 3. Production Cluster (GKE/EKS)
```bash
# Create production cluster
k8so create --type gke --name prod --workers 5

# Dependencies deployed via Flux/Argo from gitops-v2
# External Secrets syncs from GCP Secret Manager
# Crossplane provisions cloud resources
```

## Integration with Existing Repos

### gitops-v2
```
clusters/
├── first-cluster/
│   ├── app-dependencies/       # Symlink to app-dependencies
│   │   ├── databases.yaml
│   │   ├── feature-flags.yaml
│   │   └── chaos-mesh.yaml
```

### playground
```
apps/
├── my-app/
│   ├── app-dependencies.yaml   # Dependency declaration
│   └── Tiltfile                # Loads Tilt extensions
```

### lili5
```
apps/
├── production-app/
│   └── app-dependencies.yaml   # Production dependencies
```

## Dependency Versions

Managed via GitOps:

```yaml
# kustomize/bases/versions.yaml
dependencies:
  postgresql:
    chart: cnpg/cloudnative-pg
    version: 0.23.0

  redis:
    chart: bitnami/redis
    version: 20.3.0

  flagsmith:
    chart: flagsmith/flagsmith
    version: 2.4.0

  chaos-mesh:
    chart: chaos-mesh/chaos-mesh
    version: 2.7.0
```

## Cost Optimization

### Shared Resources Pattern
- **Single CNPG cluster**: Multiple databases on one cluster
- **Shared Redis**: Separate keyspaces per app
- **Shared Prometheus**: Central metrics collection

### Resource Requests/Limits
```yaml
# Small: 512Mi memory, 500m CPU
# Medium: 1Gi memory, 1 CPU
# Large: 4Gi memory, 2 CPU
```

### Auto-scaling
- HPA for stateless dependencies
- VPA for database memory tuning
- Cluster autoscaler for node scaling

## Monitoring Dependencies

```bash
# View all dependencies
kubectl get composites -A

# Check dependency health
k8so metrics --cluster dev

# Prometheus metrics
kubectl port-forward -n monitoring svc/prometheus 9090:9090
```

## Troubleshooting

### Database Connection Issues
```bash
# Check CNPG cluster status
kubectl get cluster -n dbs shared-postgres

# Check connection string secret
kubectl get secret -n dbs shared-postgres-app -o yaml
```

### Feature Flag Service Down
```bash
# Check Flagsmith pods
kubectl get pods -n apps -l app=flagsmith

# Check Flagsmith logs
kubectl logs -n apps -l app=flagsmith --tail=100
```

### Chaos Experiments Failing
```bash
# List active experiments
kubectl get podchaos,networkchaos -A

# Describe experiment
kubectl describe podchaos my-experiment
```

## Security

### Secrets Management
- Database credentials: External Secrets → GCP Secret Manager
- TLS certificates: cert-manager with Let's Encrypt
- API keys: Sealed Secrets in GitOps repo

### Network Policies
- Database access restricted by namespace
- Ingress controlled by Istio AuthorizationPolicy
- Egress limited to required services

## Best Practices

1. **Use Crossplane for infrastructure** (databases, storage, DNS)
2. **Use Kustomize/Helm for applications** (Flagsmith, Chaos Mesh)
3. **Version everything** in GitOps repo
4. **Test locally** with Tilt before deploying
5. **Monitor costs** with Prometheus metrics
6. **Backup critical data** with Velero
7. **Run chaos experiments** in non-production first

## Examples

See `docs/examples/` for complete app examples with dependencies.

## Contributing

When adding new dependencies:
1. Create Crossplane composition (if infrastructure)
2. Create Kustomize base (if application)
3. Create Tilt extension for local dev
4. Update dependency catalog
5. Add documentation
6. Test in dev environment
