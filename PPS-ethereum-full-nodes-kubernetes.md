# Problem/Proposed Solution: Ethereum Full Nodes on Kubernetes

**Date:** 2023-12-23
**Status:** Draft

---

## Problem Statement

### Current State
Our Ethereum full node infrastructure relies on OVH bare metal servers managed via **Ansible** which deploys community-maintained tooling and configures firewalls. While this provides good raw performance, it presents significant operational challenges.

### External Tooling Dependencies
The current setup uses Ansible to deploy and configure two external repositories:

1. **[eth-docker](https://github.com/ethstaker/eth-docker/)** - Community-maintained Docker compose setup for Ethereum nodes
2. **[central-proxy-docker](https://github.com/CryptoManufaktur-io/central-proxy-docker)** - Critical infrastructure component that manages:
   - **DNS records** (A records, CNAME records via Cloudflare)
   - **Traefik network configuration**
   - **Observability stack** (choice of Alloy or Prometheus/Loki/Tempo/cAdvisor)

   ⚠️ **Risk**: If central-proxy-docker breaks or upstream changes, we lose both DNS and all observability simultaneously.

This stack introduces multiple layers of tooling the team lacks expertise in:

| Component | Challenge |
|-----------|-----------|
| **Ansible** | Required for deployment, firewall config, and updates - specialized knowledge needed |
| **Traefik** | Reverse proxy with Cloudflare DNS integration - team not fully proficient |
| **Docker Networks** | Complex multi-network setup complicates metrics collection, log shipping, and troubleshooting |
| **Cloudflare DNS** | Automatic DNS management tied to Traefik labels - opaque to team |
| **Docker Compose** | Scattered configuration across multiple repos and override files |
| **Community Scripts** | Update/maintenance scripts we don't fully understand or control |
| **Local Image Builds** | eth-docker builds images locally on each node - no centralized scanning or version control |

**Result**:
- Troubleshooting requires understanding multiple unfamiliar layers, slowing incident response
- Single point of failure: central-proxy-docker controls DNS + observability - one failure blinds us and breaks routing
- Upstream changes to community repos can break our infrastructure unexpectedly

### Operational Challenges

1. **OS Patching Complexity** - Patching requires coordinated Ansible playbooks, manual verification, and extended maintenance windows
2. **Ansible Knowledge Dependency** - Operations require specialized Ansible expertise, creating knowledge silos
3. **Snapshot/Recovery Friction** - Node recovery from snapshots is manual, slow, and error-prone
4. **Limited Scalability** - Scaling requires provisioning new hardware, configuring Ansible inventory, and manual bootstrapping
5. **No Standardized Configuration** - Each node type requires different playbooks and configuration management
6. **Geographic Expansion Difficulty** - Deploying to new regions requires significant infrastructure setup
7. **Observability Gaps** - Docker networks make it difficult to route metrics/logs to our existing pipelines (Alloy → Mimir/Loki)

### Impact
- Extended time-to-recovery during incidents (unfamiliar tooling slows debugging)
- Slower patching cycles increase security exposure
- High operational overhead limits team capacity
- Geographic redundancy is difficult to achieve
- Team cannot confidently troubleshoot or modify the existing setup
- Dependency on external community projects for critical infrastructure

---

## Proposed Solution

### Architecture Overview
Deploy Ethereum full nodes on Kubernetes (EKS) using Helm charts with client diversity grouping:

```
┌─────────────────────────────────────────────────────────────────────┐
│                    Regional EKS Cluster (e.g., us-east-1)          │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  ┌─────────────────────┐  ┌─────────────────────┐                  │
│  │   geth-lighthouse   │  │   besu-teku         │                  │
│  │   StatefulSet       │  │   StatefulSet       │                  │
│  │   ┌───┐ ┌───┐      │  │   ┌───┐ ┌───┐      │                  │
│  │   │ 0 │ │ 1 │ ...  │  │   │ 0 │ │ 1 │ ...  │                  │
│  │   └───┘ └───┘      │  │   └───┘ └───┘      │                  │
│  └─────────┬──────────┘  └─────────┬──────────┘                  │
│            │                       │                              │
│            └───────────┬───────────┘                              │
│                        ▼                                          │
│              ┌─────────────────┐                                  │
│              │    Dugtrio      │  (Load Balancer)                 │
│              │    Deployment   │                                  │
│              └────────┬────────┘                                  │
│                       │                                           │
│                       ▼                                           │
│              ┌─────────────────┐                                  │
│              │  ClusterIP/NLB  │                                  │
│              └────────┬────────┘                                  │
└───────────────────────┼─────────────────────────────────────────────┘
                        │
                        ▼
              ┌─────────────────┐
              │ Global          │  (Future: Multi-region routing)
              │ Accelerator     │
              └─────────────────┘
```

### Grouping Strategy
Each client combination runs as an independent StatefulSet:
- **geth-lighthouse** - Scale independently, single endpoint
- **besu-teku** - Scale independently, single endpoint
- **nethermind-lighthouse** - Scale independently, single endpoint

Benefits:
- Scale each client type based on demand/performance
- Isolate failures to specific client implementations
- Easy A/B testing of client versions
- Independent upgrade paths per client

---

## Key Benefits

### 1. Simplified OS Patching
| Bare Metal + Ansible | Kubernetes |
|---------------------|------------|
| Manual Ansible playbook execution | Automated node rotation via managed node groups |
| Coordinated maintenance windows | Rolling updates with zero downtime |
| Per-node verification required | Health checks auto-validate |
| Hours of operational time | Minutes with `kubectl drain` |

### 2. Reduced Knowledge Requirements
| Current (OVH + Ansible + eth-docker) | Kubernetes |
|-------------------------------------|------------|
| Ansible to deploy eth-docker + configure firewalls | Standard K8s security policies |
| eth-docker + central-proxy-docker repos | Single Helm chart we own |
| Traefik + Cloudflare DNS integration | Standard K8s Ingress/Services |
| Complex Docker network topology | Standard K8s networking |
| Ansible playbooks for updates/patching | Standard Kubernetes operations |
| SSH access + firewall management | RBAC + IAM + Security Groups |
| Ad-hoc scripts for operations | Declarative GitOps (Flux) |
| Community scripts we don't control | Our own templates we fully understand |

### 3. Centralized Image Management & Security
| Current (OVH + eth-docker) | Kubernetes |
|---------------------------|------------|
| Images built locally on each node | Pull from centralized registry (ECR) |
| No visibility into what's running | Scan images before deployment |
| Version drift between nodes possible | Consistent image versions across all nodes |
| No vulnerability scanning | Integrate with security scanning (Trivy, ECR scanning) |
| Manual image updates per node | Single image tag update in values.yaml |

### 4. Faster Snapshot & Recovery
| Bare Metal + Ansible | Kubernetes |
|---------------------|------------|
| Manual snapshot coordination | EBS snapshots via VolumeSnapshot CRD |
| Custom restore scripts | `kubectl apply` from snapshot |
| Hours to recover a node | Minutes to restore PVC from snapshot |
| No standardized process | Repeatable, automated recovery |

### 5. Scalability & Portability
```yaml
# Scale up geth-lighthouse to 5 replicas
combos:
  geth-lighthouse:
    replicas: 5  # Was 2

# Deploy to new region
helm install eth-nodes ./ethereum-full-nodes \
  --set region=eu-west-1 \
  --set network=mainnet
```

- **Horizontal scaling**: Add replicas with a single value change
- **Multi-region**: Same Helm chart deploys anywhere with EKS API
- **Multi-cloud ready**: Charts work on any Kubernetes (EKS, GKE, AKS)

### 6. Operational Consistency
- **Single configuration source**: `values.yaml` defines all nodes
- **Version controlled**: GitOps with Flux for all changes
- **Auditable**: Every change tracked in git history
- **Testable**: Deploy to staging cluster first

### 7. Decoupled Infrastructure Components
| Current (central-proxy-docker) | Kubernetes |
|-------------------------------|------------|
| DNS + Observability + Proxy bundled together | Each concern is independent |
| One failure = lose DNS + metrics + logs | Failures are isolated |
| Community repo controls critical infra | We control each component separately |
| Observability tied to proxy config | Standard K8s observability (Alloy DaemonSet, existing Mimir/Loki) |
| DNS via Traefik labels + Cloudflare | External-DNS or Route53 integration |

---

## Trade-offs & Considerations

### Performance: Microseconds vs Operational Overhead

Storage latency differences are measured in **microseconds**, while network operations are in **milliseconds**:

| Environment | Storage Latency | Network RTT |
|-------------|-----------------|-------------|
| OVH bare metal | ~60 µs | 10-100+ ms |
| AWS gp3 80k IOPS | ~630 µs | 10-100+ ms |

**Storage latency is <1% of total validator operation time.** See [storage-benchmarks.md](storage-benchmarks.md) for full data.

### Community Benchmarks

Per [yorickdowne's SSD guide](https://gist.github.com/yorickdowne/f3a3e79a573bf35767cd002cc977b038) (widely referenced):
- Geth benefits from ~300 µs latency
- AWS gp3 community benchmarks: ~615 µs average
- Drives <30k IOPS are "too slow to sync"
- **Key metric:** newPayloadV* 95th/99th percentile should be <500**ms** (not µs)

### Production Validation ✅

Real p95 newPayloadV4 metrics from fully synced Besu nodes:

| Environment | Instance | Storage | p95 newPayloadV4 |
|-------------|----------|---------|------------------|
| **AWS (eth-fast)** | r8g.2xlarge | gp3 16k IOPS / 1000 MB/s | **~302ms** ✅ |
| **OVH (olpa)** | bare metal | NVMe RAID | ~329ms |

**Result: AWS outperforms OVH bare metal** on the key full node metric.

### Validated: Simpler = Better

We tested two AWS configurations to find the optimal setup:

| Config | Instance | Storage | ioping | newPayload p95 | Result |
|--------|----------|---------|--------|----------------|--------|
| **eth-fast** | r8g.2xlarge | 16k IOPS / 1000 MB/s | 678 µs | **302ms** | ✅ **Best** |
| eth-ultrafast | r8g.4xlarge | 16k IOPS / 2000 MB/s | 625 µs | 768ms | ❌ Worse |

**Key findings:**
- **Basic gp3 (16k IOPS / 1000 MB/s) is optimal** - no benefit from higher specs
- **Smaller instance (r8g.2xlarge) outperforms larger (r8g.4xlarge)**
- **No special tuning needed** - default Besu settings work best
- Storage latency (~678 µs) is NOT the bottleneck - well under 1ms
- All results well under 500ms community target

### Why Over-Provisioning Hurt Performance

The "ultrafast" config with explicit RocksDB cache tuning (`--Xplugin-rocksdb-cache-capacity=8GB`) actually degraded performance. Default settings optimized by Besu work better.

**Lesson: Don't over-engineer. The simplest, cheapest configuration performs best.**

See [storage-benchmarks.md](storage-benchmarks.md) for detailed investigation.

**Conclusion:** AWS EKS with basic gp3 storage **exceeds OVH bare metal performance**. Operational benefits come with **better performance at lower cost**.

### Cost
- **Bare metal (OVH)**: Potentially lower raw cost per node
- **Kubernetes (EKS)**:
  - AWS Savings Plans not fully evaluated
  - Factor in: reduced ops time, faster incident recovery, team velocity
  - EBS costs for storage (gp3 80k IOPS)
  - Cost of downtime/missed attestations from slower recovery

### Complexity
- **Initial setup**: Helm charts, Flux, monitoring integration
- **Ongoing**: Significantly simpler than Ansible + eth-docker + central-proxy-docker maintenance

---

## Implementation Phases

### Phase 1: POC Validation (Current)
- [x] Helm chart with multi-client support
- [x] Dugtrio load balancer integration
- [x] MEV-boost shared instance
- [x] Metrics pipeline (Alloy → Mimir)
- [ ] Benchmark sync times vs bare metal
- [ ] Document storage IOPS requirements

### Phase 2: Production Pilot
- [ ] Deploy to single production region alongside existing infra
- [ ] Validate validator performance metrics
- [ ] Establish runbooks for common operations
- [ ] Integrate with existing alerting

### Phase 3: Multi-Region Expansion
- [ ] Deploy to additional regions
- [ ] Implement Global Accelerator for geo-routing
- [ ] Automate snapshot-based recovery
- [ ] Evaluate gradual migration from bare metal

---

## Success Metrics

| Metric | Current (Bare Metal) | Target (Kubernetes) |
|--------|---------------------|---------------------|
| Time to patch OS | Hours | Minutes |
| Time to recover node | Hours | < 30 min |
| Time to scale +1 node | Days | Minutes |
| Time to deploy new region | Weeks | Hours |
| Required specialized knowledge | Ansible + bare metal | Standard Kubernetes |

---

## Open Questions

1. What are the specific IOPS requirements for each client type?
2. How does EBS gp3 performance compare to OVH NVMe for sync times?
3. What is the cost comparison including AWS Savings Plans?
4. How do we handle the transition period with both systems running?

---

## Appendix: Current POC Structure

```
ethereum-full-nodes/
├── Chart.yaml
├── values.yaml           # Client combos, resources, storage
├── templates/
│   ├── _helpers.tpl      # Shared logic for all clients
│   ├── execution.yaml    # StatefulSet for execution clients
│   ├── beacon.yaml       # StatefulSet for beacon clients
│   ├── dugtrio.yaml      # Load balancer deployment
│   └── mev-boost.yaml    # Shared MEV-boost
└── docs/
    └── PPS-ethereum-full-nodes-kubernetes.md
```
