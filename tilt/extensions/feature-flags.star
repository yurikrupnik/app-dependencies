# Tilt extension for feature flags (Flagsmith)

def feature_flags(enabled=True, environment='local'):
    """
    Deploy Flagsmith for feature flag management

    Args:
        enabled: Enable feature flags
        environment: Environment name (local, dev, staging, prod)
    """

    if not enabled:
        return

    # Deploy Flagsmith
    k8s_yaml('../app-dependencies/kustomize/bases/flagsmith')

    k8s_resource(
        'flagsmith',
        labels=['apps'],
        port_forwards=['8000:8000'],
    )

    # Port forward for local access
    local_resource(
        'flagsmith-port-forward',
        serve_cmd='kubectl port-forward -n apps svc/flagsmith 8000:8000',
        labels=['apps'],
        readiness_probe=probe(
            period_secs=5,
            exec=exec_action(['sh', '-c', 'curl -f http://localhost:8000/health || exit 1'])
        ),
    )

    print('🚩 Flagsmith available at http://localhost:8000')
    print('   Default credentials: admin / changeme')

def openfeature_provider(provider='flagsmith', sdk_key=''):
    """
    Configure OpenFeature provider

    Args:
        provider: Provider name (flagsmith, launchdarkly, etc)
        sdk_key: SDK key for the provider
    """

    config = {
        'provider': provider,
        'sdk_key': sdk_key,
        'endpoint': 'http://flagsmith.apps.svc.cluster.local:8000/api/v1/',
    }

    yaml = '''
apiVersion: v1
kind: ConfigMap
metadata:
  name: openfeature-config
  namespace: apps
data:
  provider: {provider}
  sdk-key: {sdk_key}
  endpoint: {endpoint}
'''.format(**config)

    k8s_yaml(blob(yaml))
