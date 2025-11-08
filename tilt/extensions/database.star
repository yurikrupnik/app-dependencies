# Tilt extension for database dependencies

def database(name, db_type='postgresql', size='small', persistence=True):
    """
    Provision a database for local development

    Args:
        name: Database instance name
        db_type: Type of database (postgresql, redis, mongodb, influxdb)
        size: Size tier (small, medium, large)
        persistence: Enable persistent storage
    """

    if db_type == 'postgresql':
        _postgresql(name, size, persistence)
    elif db_type == 'redis':
        _redis(name, size, persistence)
    elif db_type == 'mongodb':
        _mongodb(name, size, persistence)
    elif db_type == 'influxdb':
        _influxdb(name, size, persistence)
    else:
        fail('Unsupported database type: {}'.format(db_type))

def _postgresql(name, size, persistence):
    """Deploy PostgreSQL via CNPG"""

    resources = {
        'small': {'memory': '512Mi', 'cpu': '500m'},
        'medium': {'memory': '1Gi', 'cpu': '1'},
        'large': {'memory': '2Gi', 'cpu': '2'},
    }

    res = resources[size]

    yaml = '''
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: {name}
  namespace: dbs
spec:
  instances: 1
  storage:
    size: 5Gi
    storageClass: standard
  bootstrap:
    initdb:
      database: {name}
      owner: {name}
  resources:
    requests:
      memory: {memory}
      cpu: {cpu}
    limits:
      memory: {memory}
      cpu: {cpu}
'''.format(name=name, memory=res['memory'], cpu=res['cpu'])

    k8s_yaml(blob(yaml))
    k8s_resource(
        name,
        labels=['databases'],
        port_forwards=['5432:5432'],
    )

    # Port forward service
    local_resource(
        name + '-port-forward',
        serve_cmd='kubectl port-forward -n dbs svc/{}-rw 5432:5432'.format(name),
        labels=['databases'],
        readiness_probe=probe(
            period_secs=5,
            exec=exec_action(['sh', '-c', 'nc -z localhost 5432'])
        ),
    )

def _redis(name, size, persistence):
    """Deploy Redis"""

    resources = {
        'small': {'memory': '256Mi', 'cpu': '250m'},
        'medium': {'memory': '512Mi', 'cpu': '500m'},
        'large': {'memory': '1Gi', 'cpu': '1'},
    }

    res = resources[size]

    volume = '''
        - name: data
          persistentVolumeClaim:
            claimName: {}-data
''' if persistence else '''
        - name: data
          emptyDir: {{}}
'''

    yaml = '''
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {name}
  namespace: dbs
spec:
  replicas: 1
  selector:
    matchLabels:
      app: {name}
  template:
    metadata:
      labels:
        app: {name}
    spec:
      containers:
        - name: redis
          image: redis:7-alpine
          ports:
            - containerPort: 6379
          resources:
            requests:
              memory: {memory}
              cpu: {cpu}
            limits:
              memory: {memory}
              cpu: {cpu}
          volumeMounts:
            - name: data
              mountPath: /data
      volumes:
{volume}
---
apiVersion: v1
kind: Service
metadata:
  name: {name}
  namespace: dbs
spec:
  type: ClusterIP
  ports:
    - port: 6379
      targetPort: 6379
  selector:
    app: {name}
'''.format(name=name, memory=res['memory'], cpu=res['cpu'], volume=volume.format(name))

    k8s_yaml(blob(yaml))
    k8s_resource(
        name,
        labels=['databases'],
    )

    local_resource(
        name + '-port-forward',
        serve_cmd='kubectl port-forward -n dbs svc/{} 6379:6379'.format(name),
        labels=['databases'],
        readiness_probe=probe(
            period_secs=5,
            exec=exec_action(['sh', '-c', 'nc -z localhost 6379'])
        ),
    )

def _mongodb(name, size, persistence):
    """Deploy MongoDB"""
    print('MongoDB support coming soon')

def _influxdb(name, size, persistence):
    """Deploy InfluxDB"""
    print('InfluxDB support coming soon')
