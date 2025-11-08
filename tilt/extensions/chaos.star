# Tilt extension for Chaos Mesh

def chaos_mesh(enabled=False):
    """
    Deploy Chaos Mesh for chaos engineering

    Args:
        enabled: Enable chaos mesh (default: False for safety)
    """

    if not enabled:
        print('⚠️  Chaos Mesh disabled (set enabled=True to enable)')
        return

    # Deploy Chaos Mesh
    k8s_yaml('../app-dependencies/kustomize/bases/chaos-mesh')

    k8s_resource(
        'chaos-mesh',
        labels=['chaos'],
    )

    # Port forward dashboard
    local_resource(
        'chaos-dashboard',
        serve_cmd='kubectl port-forward -n chaos-mesh svc/chaos-dashboard 2333:2333',
        labels=['chaos'],
        readiness_probe=probe(
            period_secs=5,
            exec=exec_action(['sh', '-c', 'curl -f http://localhost:2333 || exit 1'])
        ),
    )

    print('⚡ Chaos Mesh Dashboard available at http://localhost:2333')

def pod_failure_experiment(name, namespace, label_selector, duration='30s'):
    """
    Create a pod failure experiment

    Args:
        name: Experiment name
        namespace: Target namespace
        label_selector: Label selector for target pods
        duration: Duration of the experiment
    """

    yaml = '''
apiVersion: chaos-mesh.org/v1alpha1
kind: PodChaos
metadata:
  name: {name}
  namespace: chaos-mesh
spec:
  action: pod-failure
  mode: one
  duration: "{duration}"
  selector:
    namespaces:
      - {namespace}
    labelSelectors:
      {label_selector}
'''.format(
        name=name,
        namespace=namespace,
        label_selector=label_selector,
        duration=duration,
    )

    k8s_yaml(blob(yaml))
    print('⚡ Created pod failure experiment: {}'.format(name))

def network_latency_experiment(name, namespace, label_selector, latency='100ms', duration='1m'):
    """
    Create a network latency experiment

    Args:
        name: Experiment name
        namespace: Target namespace
        label_selector: Label selector for target pods
        latency: Latency to inject
        duration: Duration of the experiment
    """

    yaml = '''
apiVersion: chaos-mesh.org/v1alpha1
kind: NetworkChaos
metadata:
  name: {name}
  namespace: chaos-mesh
spec:
  action: delay
  mode: one
  selector:
    namespaces:
      - {namespace}
    labelSelectors:
      {label_selector}
  delay:
    latency: "{latency}"
    correlation: "100"
    jitter: "0ms"
  duration: "{duration}"
'''.format(
        name=name,
        namespace=namespace,
        label_selector=label_selector,
        latency=latency,
        duration=duration,
    )

    k8s_yaml(blob(yaml))
    print('⚡ Created network latency experiment: {}'.format(name))

def cpu_stress_experiment(name, namespace, label_selector, workers=2, load=80, duration='2m'):
    """
    Create a CPU stress experiment

    Args:
        name: Experiment name
        namespace: Target namespace
        label_selector: Label selector for target pods
        workers: Number of stress workers
        load: CPU load percentage
        duration: Duration of the experiment
    """

    yaml = '''
apiVersion: chaos-mesh.org/v1alpha1
kind: StressChaos
metadata:
  name: {name}
  namespace: chaos-mesh
spec:
  mode: one
  selector:
    namespaces:
      - {namespace}
    labelSelectors:
      {label_selector}
  stressors:
    cpu:
      workers: {workers}
      load: {load}
  duration: "{duration}"
'''.format(
        name=name,
        namespace=namespace,
        label_selector=label_selector,
        workers=workers,
        load=load,
        duration=duration,
    )

    k8s_yaml(blob(yaml))
    print('⚡ Created CPU stress experiment: {}'.format(name))
