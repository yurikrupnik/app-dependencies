# Quick Start Guide

Get started with app-dependencies in 5 minutes.

## Prerequisites

- Kubernetes cluster (Kind for local, GKE/EKS for production)
- kubectl configured
- Tilt (for local development)
- Crossplane installed (for infrastructure provisioning)

## Local Development Setup

### 1. Start Tilt with Dependencies

Create a Tiltfile in your app:

```python
# Tiltfile
load('~/app-dependencies/tilt/extensions/database.star', 'database')
load('~/app-dependencies/tilt/extensions/feature-flags.star', 'feature_flags')
load('~/app-dependencies/tilt/extensions/observability.star', 'observability', 'grafana')

allow_k8s_contexts('kind')

# Provision PostgreSQL database
database('my-app-db', db_type='postgresql', size='small')

# Provision Redis cache
database('my-app-cache', db_type='redis', size='small', persistence=False)

# Enable feature flags
feature_flags(enabled=True)

# Enable observability
observability(metrics=True)
grafana()

# Your app
docker_build('my-app', context='.')
k8s_yaml('k8s/deployment.yaml')
k8s_resource('my-app', port_forwards=['8080:8080'])
```

### 2. Start Tilt

```bash
cd your-app
tilt up
```

### 3. Access Services

- **Your App**: http://localhost:8080
- **Flagsmith**: http://localhost:8000
- **Prometheus**: http://localhost:9090
- **Grafana**: http://localhost:3000
- **PostgreSQL**: localhost:5432
- **Redis**: localhost:6379

## Production Setup

### 1. Install Crossplane Compositions

```bash
# Install PostgreSQL composition
kubectl apply -f ~/app-dependencies/crossplane/compositions/postgresql-composition.yaml

# Install Redis composition
kubectl apply -f ~/app-dependencies/crossplane/compositions/redis-composition.yaml
```

### 2. Create Database Claims

```bash
# Create your app's dependencies
cat <<EOF | kubectl apply -f -
apiVersion: database.krupnik.dev/v1alpha1
kind: PostgreSQLDatabase
metadata:
  name: my-app-db
  namespace: apps
spec:
  size: medium
  storageSize: 20Gi
  databaseName: myapp
  backup: true
---
apiVersion: cache.krupnik.dev/v1alpha1
kind: RedisCache
metadata:
  name: my-app-cache
  namespace: apps
spec:
  size: small
  persistence: false
EOF
```

### 3. Deploy Application Dependencies

```bash
# Deploy Flagsmith
kubectl apply -k ~/app-dependencies/kustomize/bases/flagsmith

# Deploy Chaos Mesh (optional)
kubectl apply -k ~/app-dependencies/kustomize/bases/chaos-mesh

# Deploy Observability
kubectl apply -k ~/app-dependencies/kustomize/bases/observability
```

### 4. Check Status

```bash
# Check Crossplane resources
kubectl get composites -A
kubectl get claims -A

# Check application dependencies
kubectl get pods -n apps
kubectl get svc -n apps

# Check databases
kubectl get cluster -n dbs
kubectl get pods -n dbs
```

### 5. Get Connection Details

```bash
# Get database connection secret
kubectl get secret my-app-db-connection -n apps -o yaml

# Connection string will be in the secret
# host: my-app-db-rw.dbs.svc.cluster.local
# port: 5432
# database: myapp
```

## Application Integration

### Connect to PostgreSQL

**Python**:
```python
import os
import psycopg2

conn = psycopg2.connect(
    host=os.environ["DATABASE_HOST"],
    port=os.environ["DATABASE_PORT"],
    database=os.environ["DATABASE_NAME"],
    user=os.environ["DATABASE_USER"],
    password=os.environ["DATABASE_PASSWORD"],
)
```

**Rust**:
```rust
use sqlx::postgres::PgPoolOptions;

let database_url = format!(
    "postgres://{}:{}@{}:{}/{}",
    env::var("DATABASE_USER")?,
    env::var("DATABASE_PASSWORD")?,
    env::var("DATABASE_HOST")?,
    env::var("DATABASE_PORT")?,
    env::var("DATABASE_NAME")?,
);

let pool = PgPoolOptions::new()
    .max_connections(5)
    .connect(&database_url)
    .await?;
```

### Connect to Redis

**Python**:
```python
import redis

r = redis.Redis(
    host=os.environ["REDIS_HOST"],
    port=int(os.environ["REDIS_PORT"]),
    decode_responses=True,
)
```

**Rust**:
```rust
use redis::Client;

let redis_url = format!(
    "redis://{}:{}",
    env::var("REDIS_HOST")?,
    env::var("REDIS_PORT")?,
);

let client = Client::open(redis_url)?;
let mut con = client.get_connection()?;
```

### Use Feature Flags

**Python**:
```python
from flagsmith import Flagsmith

flagsmith = Flagsmith(
    environment_key=os.environ["FLAGSMITH_KEY"],
    api_url=os.environ["FLAGSMITH_URL"],
)

if flagsmith.feature_enabled("new-feature"):
    # New feature code
    pass
```

**Rust**:
```rust
use flagsmith::{Flagsmith, FlagsmithOptions};

let mut options = FlagsmithOptions::default();
options.api_url = env::var("FLAGSMITH_URL")?;

let flagsmith = Flagsmith::new(
    &env::var("FLAGSMITH_KEY")?,
    options,
);

if flagsmith.feature_enabled("new-feature", None)? {
    // New feature code
}
```

### Export Prometheus Metrics

**Python**:
```python
from prometheus_client import Counter, start_http_server

request_count = Counter('app_requests_total', 'Total requests')

@app.route('/metrics')
def metrics():
    request_count.inc()
    return Response(generate_latest(), mimetype='text/plain')

# Add annotations to deployment
# annotations:
#   prometheus.io/scrape: "true"
#   prometheus.io/port: "8080"
#   prometheus.io/path: "/metrics"
```

**Rust**:
```rust
use prometheus::{Encoder, TextEncoder, Counter, register_counter};

let request_count = register_counter!(
    "app_requests_total",
    "Total requests"
).unwrap();

// In your metrics endpoint
request_count.inc();

let encoder = TextEncoder::new();
let metric_families = prometheus::gather();
encoder.encode(&metric_families, &mut buffer).unwrap();
```

## Environment Variables

Set these in your deployment:

```yaml
env:
  - name: DATABASE_HOST
    valueFrom:
      secretKeyRef:
        name: my-app-db-connection
        key: host
  - name: DATABASE_PORT
    valueFrom:
      secretKeyRef:
        name: my-app-db-connection
        key: port
  - name: DATABASE_NAME
    valueFrom:
      secretKeyRef:
        name: my-app-db-connection
        key: database
  - name: REDIS_HOST
    value: my-app-cache.dbs.svc.cluster.local
  - name: REDIS_PORT
    value: "6379"
  - name: FLAGSMITH_URL
    value: http://flagsmith.apps.svc.cluster.local:8000/api/v1/
  - name: FLAGSMITH_KEY
    valueFrom:
      secretKeyRef:
        name: flagsmith-keys
        key: environment-key
```

## Troubleshooting

### Database not connecting

```bash
# Check database pod
kubectl get pods -n dbs -l app=my-app-db

# Check database logs
kubectl logs -n dbs -l app=my-app-db

# Check connection secret
kubectl get secret my-app-db-connection -n apps -o yaml

# Test connection
kubectl run -it --rm debug --image=postgres:15 --restart=Never -- \
  psql -h my-app-db-rw.dbs.svc.cluster.local -U app -d myapp
```

### Flagsmith not accessible

```bash
# Check Flagsmith pod
kubectl get pods -n apps -l app=flagsmith

# Check Flagsmith logs
kubectl logs -n apps -l app=flagsmith --tail=100

# Port-forward to test locally
kubectl port-forward -n apps svc/flagsmith 8000:8000
curl http://localhost:8000/health
```

### Metrics not appearing in Prometheus

```bash
# Check pod annotations
kubectl get pod -n apps <pod-name> -o yaml | grep prometheus

# Check Prometheus targets
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Visit http://localhost:9090/targets
```

## Next Steps

- Read the [Dependency Catalog](dependency-catalog.md) for all available dependencies
- Review [Best Practices](best-practices.md)
- Set up [GitOps Integration](gitops-integration.md)
- Configure [Monitoring and Alerts](monitoring.md)
- Try [Chaos Experiments](chaos-experiments.md)

## Examples

See complete examples in `tilt/examples/` and `kustomize/overlays/`.

## Getting Help

- Check [Troubleshooting Guide](troubleshooting.md)
- Review logs in Tilt UI
- Check Kubernetes events: `kubectl get events -n apps --sort-by='.lastTimestamp'`
