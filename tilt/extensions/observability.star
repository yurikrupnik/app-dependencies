# Tilt extension for observability stack

def observability(metrics=True, logs=True, traces=True):
    """
    Deploy observability stack (Prometheus, Grafana, Loki, Tempo)

    Args:
        metrics: Enable metrics collection (Prometheus)
        logs: Enable log aggregation (Loki)
        traces: Enable distributed tracing (Tempo)
    """

    if metrics:
        _prometheus()

    if logs:
        _loki()

    if traces:
        _tempo()

def _prometheus():
    """Deploy Prometheus for metrics"""

    yaml = '''
apiVersion: v1
kind: ConfigMap
metadata:
  name: prometheus-config
  namespace: monitoring
data:
  prometheus.yml: |
    global:
      scrape_interval: 15s
      evaluation_interval: 15s
    scrape_configs:
      - job_name: 'kubernetes-pods'
        kubernetes_sd_configs:
          - role: pod
        relabel_configs:
          - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
            action: keep
            regex: true
          - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_path]
            action: replace
            target_label: __metrics_path__
            regex: (.+)
          - source_labels: [__address__, __meta_kubernetes_pod_annotation_prometheus_io_port]
            action: replace
            regex: ([^:]+)(?::\\d+)?;(\\d+)
            replacement: $1:$2
            target_label: __address__
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: prometheus
  namespace: monitoring
spec:
  replicas: 1
  selector:
    matchLabels:
      app: prometheus
  template:
    metadata:
      labels:
        app: prometheus
    spec:
      containers:
        - name: prometheus
          image: prom/prometheus:latest
          ports:
            - containerPort: 9090
          volumeMounts:
            - name: config
              mountPath: /etc/prometheus
          resources:
            requests:
              memory: "512Mi"
              cpu: "250m"
            limits:
              memory: "1Gi"
              cpu: "500m"
      volumes:
        - name: config
          configMap:
            name: prometheus-config
---
apiVersion: v1
kind: Service
metadata:
  name: prometheus
  namespace: monitoring
spec:
  type: ClusterIP
  ports:
    - port: 9090
      targetPort: 9090
  selector:
    app: prometheus
'''

    k8s_yaml(blob(yaml))
    k8s_resource('prometheus', labels=['observability'])

    local_resource(
        'prometheus-port-forward',
        serve_cmd='kubectl port-forward -n monitoring svc/prometheus 9090:9090',
        labels=['observability'],
        readiness_probe=probe(
            period_secs=5,
            exec=exec_action(['sh', '-c', 'curl -f http://localhost:9090/-/healthy || exit 1'])
        ),
    )

    print('📊 Prometheus available at http://localhost:9090')

def _loki():
    """Deploy Loki for logs"""
    print('📝 Loki configuration coming soon')

def _tempo():
    """Deploy Tempo for traces"""
    print('🔍 Tempo configuration coming soon')

def grafana():
    """Deploy Grafana dashboards"""

    yaml = '''
apiVersion: apps/v1
kind: Deployment
metadata:
  name: grafana
  namespace: monitoring
spec:
  replicas: 1
  selector:
    matchLabels:
      app: grafana
  template:
    metadata:
      labels:
        app: grafana
    spec:
      containers:
        - name: grafana
          image: grafana/grafana:latest
          ports:
            - containerPort: 3000
          env:
            - name: GF_AUTH_ANONYMOUS_ENABLED
              value: "true"
            - name: GF_AUTH_ANONYMOUS_ORG_ROLE
              value: "Admin"
          resources:
            requests:
              memory: "256Mi"
              cpu: "100m"
            limits:
              memory: "512Mi"
              cpu: "250m"
---
apiVersion: v1
kind: Service
metadata:
  name: grafana
  namespace: monitoring
spec:
  type: ClusterIP
  ports:
    - port: 3000
      targetPort: 3000
  selector:
    app: grafana
'''

    k8s_yaml(blob(yaml))
    k8s_resource('grafana', labels=['observability'])

    local_resource(
        'grafana-port-forward',
        serve_cmd='kubectl port-forward -n monitoring svc/grafana 3000:3000',
        labels=['observability'],
        readiness_probe=probe(
            period_secs=5,
            exec=exec_action(['sh', '-c', 'curl -f http://localhost:3000/api/health || exit 1'])
        ),
    )

    print('📈 Grafana available at http://localhost:3000')
