# DNS Redundancy Planning for AWS

**Date:** 2023-12-23
**Status:** Draft
**Related:** PPS-ethereum-full-nodes-kubernetes.md

---

## Current State

DNS is currently managed by central-proxy-docker via Traefik + Cloudflare integration:
- A records and CNAME records created via Traefik labels
- Single point of failure tied to the proxy container
- No health-check-based failover

---

## AWS DNS Redundancy Options

### Option A: Route53 with Health Checks
**Best for:** Single-region start, simple setup

```
                    ┌─────────────────┐
                    │    Route53      │
                    │  Health Checks  │
                    └────────┬────────┘
                             │
              ┌──────────────┼──────────────┐
              ▼              ▼              ▼
         ┌────────┐    ┌────────┐    ┌────────┐
         │ NLB-1  │    │ NLB-2  │    │ NLB-3  │
         │us-east │    │eu-west │    │ap-south│
         └────────┘    └────────┘    └────────┘
```

**How it works:**
- Route53 monitors endpoint health (TCP/HTTP checks on port 5052)
- Failover routing policy automatically removes unhealthy endpoints
- Latency-based routing sends clients to nearest healthy region

**Pros:**
- Simple to set up
- Native AWS integration
- Health checks are independent of application

**Cons:**
- DNS TTL means failover takes 60-300 seconds
- Clients cache DNS responses

---

### Option B: AWS Global Accelerator
**Best for:** Multi-region, instant failover requirements

```
                    ┌─────────────────┐
                    │ Global Accel.   │
                    │ Anycast IPs     │
                    │ (static)        │
                    └────────┬────────┘
                             │
              ┌──────────────┼──────────────┐
              ▼              ▼              ▼
         ┌────────┐    ┌────────┐    ┌────────┐
         │ EKS    │    │ EKS    │    │ EKS    │
         │us-east │    │eu-west │    │ap-south│
         └────────┘    └────────┘    └────────┘
```

**How it works:**
- Static anycast IP addresses (no DNS propagation needed)
- Traffic enters AWS edge network immediately
- Health checks with instant failover (<30 seconds)
- Routes to nearest healthy endpoint based on network latency

**Pros:**
- Instant failover (no DNS TTL delays)
- Static IPs (can be allowlisted by validators)
- Better performance via AWS backbone

**Cons:**
- Additional cost (~$18/month base + data transfer)
- Requires NLB or ALB endpoints

---

### Option C: Hybrid (Route53 + Global Accelerator)
**Best for:** Production multi-region with friendly DNS names

```
     eth-nodes.galaxy.com
              │
              ▼
        ┌──────────┐
        │ Route53  │──── CNAME to Global Accelerator
        └──────────┘
              │
              ▼
     ┌─────────────────┐
     │ Global Accel.   │
     │ xxxx.awsglobal  │
     │ accelerator.com │
     └────────┬────────┘
              │
     ┌────────┴────────┐
     ▼                 ▼
  us-east-1        eu-west-1
```

**How it works:**
- Route53 provides friendly DNS name
- CNAME points to Global Accelerator
- Global Accelerator handles health checks and routing

---

## Kubernetes Integration: External-DNS

Automatically manages Route53 records based on Kubernetes Services:

```yaml
# Install external-dns via Helm
# It watches Services and creates Route53 records automatically

apiVersion: v1
kind: Service
metadata:
  name: dugtrio
  annotations:
    external-dns.alpha.kubernetes.io/hostname: eth-us-east.galaxy.com
    external-dns.alpha.kubernetes.io/ttl: "60"
spec:
  type: LoadBalancer
  ports:
    - port: 5052
      targetPort: 5052
```

**Benefits:**
- No manual DNS management
- Records auto-created when Service is deployed
- Records auto-deleted when Service is removed
- Works with Route53, Cloudflare, or other providers

---

## Comparison

| Aspect | Current (Traefik + Cloudflare) | Route53 | Global Accelerator |
|--------|-------------------------------|---------|-------------------|
| Failover time | Manual | 60-300s (TTL) | <30s |
| Health checks | None (tied to Traefik) | Independent | Independent |
| Multi-region | No | Yes | Yes |
| Static IPs | No | No | Yes |
| K8s integration | Traefik labels | External-DNS | External-DNS + NLB |
| Cost | Cloudflare free tier | ~$0.50/zone + queries | ~$18/mo + transfer |
| SLA | Cloudflare SLA | 100% | 99.99% |

---

## Recommended Approach

### Phase 1: Single Region (Now)
1. Deploy EKS cluster with NLB for Dugtrio
2. Create Route53 hosted zone
3. Install External-DNS to manage records
4. Configure Route53 health checks on NLB endpoint

### Phase 2: Multi-Region (Future)
1. Deploy EKS clusters in additional regions
2. Create Global Accelerator with endpoint groups per region
3. Point Route53 to Global Accelerator
4. Health checks provide automatic regional failover

---

## Open Questions

1. Do we need static IPs for validator allowlisting? (If yes, Global Accelerator is required)
2. What is acceptable failover time for validators?
3. Do we want to keep Cloudflare in the chain (e.g., for DDoS protection) or go direct to AWS?
