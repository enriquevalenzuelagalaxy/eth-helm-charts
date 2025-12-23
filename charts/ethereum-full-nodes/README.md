# Ethereum Full Nodes Helm Chart

Deploy scalable Ethereum full node clusters with Dugtrio load balancing for high-performance validator infrastructure.

## Features

- **Multi-client support**: Geth, Besu, Nethermind, Reth (execution) + Lighthouse, Teku, Prysm (beacon)
- **Scalable combos**: Each execution+beacon pair can scale independently with indexed replicas
- **Dugtrio load balancer**: Routes validator requests to healthy beacon nodes
- **MEV-boost**: Shared MEV-boost instance for all beacon nodes
- **Flux-ready**: GitOps-friendly with HelmRelease examples
- **Multi-region**: Deploy to multiple AWS regions with region-specific values

## Architecture

```
                    ┌─────────────────┐
                    │    Validators   │
                    │  (Lighthouse +  │
                    │   Web3Signer)   │
                    └────────┬────────┘
                             │
                    ┌────────▼────────┐
                    │     Dugtrio     │
                    │  (Beacon LB)    │
                    └────────┬────────┘
                             │
        ┌────────────────────┼────────────────────┐
        │                    │                    │
┌───────▼───────┐   ┌───────▼───────┐   ┌───────▼───────┐
│geth-lighthouse│   │   besu-teku   │   │  nethermind-  │
│      -0       │   │      -0       │   │  lighthouse-0 │
├───────────────┤   ├───────────────┤   ├───────────────┤
│geth-lighthouse│   │   besu-teku   │   │  nethermind-  │
│      -1       │   │      -1       │   │  lighthouse-1 │
├───────────────┤   ├───────────────┤   ├───────────────┤
│geth-lighthouse│   │   besu-teku   │   │  nethermind-  │
│      -2       │   │      -2       │   │  lighthouse-2 │
└───────────────┘   └───────────────┘   └───────────────┘
        │                    │                    │
        └────────────────────┼────────────────────┘
                             │
                    ┌────────▼────────┐
                    │    MEV-Boost    │
                    └─────────────────┘
```

## Quick Start

### Manual Deployment

```bash
# Add the repo (if using a helm repo)
helm repo add bce https://your-org.github.io/helm-charts

# Deploy to us-east-1
helm install eth-us-east-1 ./ethereum-full-nodes \
  -f examples/values/us-east-1.yaml \
  -n eth-us-east-1 \
  --create-namespace

# Scale by updating replicas
helm upgrade eth-us-east-1 ./ethereum-full-nodes \
  -f examples/values/us-east-1.yaml \
  --set combos.geth-lighthouse.replicas=5 \
  -n eth-us-east-1
```

### GitOps with Flux

```bash
# Apply the Flux HelmRelease
kubectl apply -f examples/flux/helmrelease-us-east-1.yaml
```

## Configuration

### Scaling Validators per Region

| Validators | Recommended Nodes | Config |
|------------|-------------------|--------|
| 5,000 | 3 (1 per client) | `replicas: 1` each |
| 15,000 | 9 (3 per client) | `replicas: 3` each |
| 20,000 | 12 (4 per client) | `replicas: 4` each |
| 50,000 | 30 (10 per client) | `replicas: 10` each |

### Values Structure

```yaml
region: us-east-1
network: mainnet

combos:
  geth-lighthouse:
    enabled: true
    replicas: 3          # Creates geth-lighthouse-0, -1, -2
    execution:
      image:
        repository: ethereum/client-go
        tag: stable
      extraArgs: [...]
      resources: {}
      nodeSelector: {}
      tolerations: []
    beacon:
      image:
        repository: sigp/lighthouse
        tag: latest
      # ... same structure

  besu-teku:
    enabled: true
    replicas: 3

  nethermind-lighthouse:
    enabled: true
    replicas: 3

  # Add new combos easily
  reth-prysm:
    enabled: false
    replicas: 1

dugtrio:
  enabled: true
  replicas: 2

mevBoost:
  enabled: true
  relays:
    - name: flashbots
      url: "https://..."
```

## Operations

### Rolling Upgrades

Update one client type at a time for safety:

```bash
# 1. Update geth-lighthouse first
helm upgrade eth-us-east-1 ./ethereum-full-nodes \
  --set combos.geth-lighthouse.execution.image.tag=v1.14.0 \
  -n eth-us-east-1

# 2. Monitor for issues
kubectl get pods -n eth-us-east-1 -w

# 3. If healthy, update next client type
helm upgrade eth-us-east-1 ./ethereum-full-nodes \
  --set combos.besu-teku.execution.image.tag=24.6.0 \
  -n eth-us-east-1
```

### Canary Deployment

Scale one combo to test, then roll out:

```bash
# Deploy with 1 replica first
helm install eth-canary ./ethereum-full-nodes \
  --set combos.geth-lighthouse.replicas=1 \
  --set combos.besu-teku.enabled=false \
  --set combos.nethermind-lighthouse.enabled=false \
  -n eth-canary

# Verify, then scale
helm upgrade eth-canary ./ethereum-full-nodes \
  --set combos.geth-lighthouse.replicas=3 \
  --set combos.besu-teku.enabled=true \
  --set combos.besu-teku.replicas=3 \
  -n eth-canary
```

### Draining a Node for Maintenance

```bash
# Scale down one specific combo instance
kubectl scale sts geth-lighthouse-0-execution --replicas=0 -n eth-us-east-1
kubectl scale sts geth-lighthouse-0-beacon --replicas=0 -n eth-us-east-1

# Dugtrio automatically routes away from unhealthy nodes
# Perform maintenance...

# Scale back up
kubectl scale sts geth-lighthouse-0-execution --replicas=1 -n eth-us-east-1
kubectl scale sts geth-lighthouse-0-beacon --replicas=1 -n eth-us-east-1
```

### Adding a New Client Combo

```yaml
# In values.yaml
combos:
  reth-lodestar:
    enabled: true
    replicas: 2
    execution:
      image:
        repository: ghcr.io/paradigmxyz/reth
        tag: latest
      extraArgs:
        - --authrpc.jwtsecret=/jwt/jwt.hex
    beacon:
      image:
        repository: chainsafe/lodestar
        tag: latest
```

## Multi-Region Setup

### Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                   AWS Global Accelerator                     │
│            (routes to closest healthy region)                │
└──────────────┬──────────────────┬──────────────────┬────────┘
               │                  │                  │
       ┌───────▼───────┐  ┌───────▼───────┐  ┌───────▼───────┐
       │   eu-west-1   │  │  us-east-1    │  │ ap-southeast  │
       │   (20k val)   │  │  (15k val)    │  │   (5k val)    │
       └───────┬───────┘  └───────┬───────┘  └───────┬───────┘
               │                  │                  │
       ┌───────▼───────┐  ┌───────▼───────┐  ┌───────▼───────┐
       │   Dugtrio     │  │   Dugtrio     │  │   Dugtrio     │
       │    (NLB)      │  │    (NLB)      │  │    (NLB)      │
       └───────────────┘  └───────────────┘  └───────────────┘
```

### Deploy to Multiple Regions

```bash
# Deploy to each region
helm install eth-eu-west-1 ./ethereum-full-nodes \
  -f examples/values/eu-west-1.yaml \
  -n eth-eu-west-1 --create-namespace

helm install eth-us-east-1 ./ethereum-full-nodes \
  -f examples/values/us-east-1.yaml \
  -n eth-us-east-1 --create-namespace

helm install eth-ap-southeast-1 ./ethereum-full-nodes \
  -f examples/values/ap-southeast-1.yaml \
  -n eth-ap-southeast-1 --create-namespace
```

### Global Accelerator Setup

```bash
# Create Global Accelerator
aws globalaccelerator create-accelerator \
  --name eth-validators \
  --ip-address-type IPV4

# Add listener for beacon API (5052)
aws globalaccelerator create-listener \
  --accelerator-arn $ACCELERATOR_ARN \
  --port-ranges FromPort=5052,ToPort=5052 \
  --protocol TCP

# Add endpoint groups for each region's Dugtrio NLB
# (pointing to the NLB created by dugtrio.service.type=LoadBalancer)
```

## Monitoring

### Prometheus Metrics

All components expose Prometheus metrics:

| Component | Port | Path |
|-----------|------|------|
| Execution | 6060 | /metrics |
| Beacon | 5054 | /metrics |
| Dugtrio | 9090 | /metrics |

### Key Metrics to Watch

```promql
# Beacon sync status
lighthouse_beacon_head_slot

# Execution peer count
geth_p2p_peers

# Dugtrio request latency
dugtrio_request_duration_seconds

# MEV-boost relay status
mev_boost_relay_status
```

## Troubleshooting

### Beacon Not Syncing

```bash
# Check sync status
kubectl exec -n eth-us-east-1 geth-lighthouse-0-beacon-0 -c beacon -- \
  wget -qO- http://localhost:5052/eth/v1/node/syncing

# Check execution connection
kubectl logs -n eth-us-east-1 geth-lighthouse-0-beacon-0 -c beacon | grep -i execution
```

### Execution Connection Issues

```bash
# Verify JWT secret matches
kubectl get secret geth-lighthouse-0-jwt -n eth-us-east-1 -o jsonpath='{.data.jwt\.hex}' | base64 -d

# Check auth RPC is listening
kubectl exec -n eth-us-east-1 geth-lighthouse-0-execution-0 -c execution -- \
  netstat -tlnp | grep 8551
```

### Dugtrio Not Routing

```bash
# Check Dugtrio logs
kubectl logs -n eth-us-east-1 deploy/eth-us-east-1-dugtrio

# Verify backend endpoints
kubectl exec -n eth-us-east-1 deploy/eth-us-east-1-dugtrio -- \
  cat /config/dugtrio.yaml
```

## Files

```
ethereum-full-nodes/
├── Chart.yaml
├── values.yaml
├── README.md
├── templates/
│   ├── _helpers.tpl
│   ├── NOTES.txt
│   ├── serviceaccount.yaml
│   ├── combos/
│   │   └── combo.yaml          # Execution + Beacon per combo
│   ├── dugtrio/
│   │   ├── configmap.yaml
│   │   ├── deployment.yaml
│   │   └── service.yaml
│   └── mev-boost/
│       ├── deployment.yaml
│       └── service.yaml
└── examples/
    ├── values/
    │   ├── us-east-1.yaml
    │   ├── eu-west-1.yaml
    │   └── ap-southeast-1.yaml
    └── flux/
        ├── helmrelease-us-east-1.yaml
        ├── helmrelease-eu-west-1.yaml
        └── kustomization.yaml
```
