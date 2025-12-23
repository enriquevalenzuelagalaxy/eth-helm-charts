# ethereum-full-nodes

![Version: 0.1.0](https://img.shields.io/badge/Version-0.1.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 1.0.0](https://img.shields.io/badge/AppVersion-1.0.0-informational?style=flat-square)

Deploy scalable Ethereum full node clusters with load balancing for validator infrastructure

## Maintainers

| Name | Email | Url |
| ---- | ------ | --- |
| BCE | <infra@bce.io> |  |

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| checkpointSyncUrl | string | `"https://beaconstate.info"` |  |
| combos.besu-teku.beacon.extraArgs[0] | string | `"--p2p-peer-upper-bound=100"` |  |
| combos.besu-teku.beacon.image.repository | string | `"consensys/teku"` |  |
| combos.besu-teku.beacon.image.tag | string | `"latest"` |  |
| combos.besu-teku.beacon.javaOpts | string | `"-Xmx12g -Xms8g"` |  |
| combos.besu-teku.beacon.nodeSelector | object | `{}` |  |
| combos.besu-teku.beacon.resources | object | `{}` |  |
| combos.besu-teku.beacon.tolerations | list | `[]` |  |
| combos.besu-teku.enabled | bool | `true` |  |
| combos.besu-teku.execution.extraArgs[0] | string | `"--sync-mode=SNAP"` |  |
| combos.besu-teku.execution.extraArgs[1] | string | `"--data-storage-format=BONSAI"` |  |
| combos.besu-teku.execution.extraArgs[2] | string | `"--rpc-http-api=ETH,NET,ENGINE,ADMIN,DEBUG,TRACE,WEB3,TXPOOL"` |  |
| combos.besu-teku.execution.extraArgs[3] | string | `"--rpc-ws-api=ETH,NET,ENGINE,ADMIN,DEBUG,TRACE,WEB3,TXPOOL"` |  |
| combos.besu-teku.execution.extraArgs[4] | string | `"--Xplugin-rocksdb-high-spec-enabled=true"` |  |
| combos.besu-teku.execution.extraArgs[5] | string | `"--max-peers=100"` |  |
| combos.besu-teku.execution.image.repository | string | `"hyperledger/besu"` |  |
| combos.besu-teku.execution.image.tag | string | `"latest"` |  |
| combos.besu-teku.execution.nodeSelector | object | `{}` |  |
| combos.besu-teku.execution.resources | object | `{}` |  |
| combos.besu-teku.execution.tolerations | list | `[]` |  |
| combos.besu-teku.replicas | int | `1` |  |
| combos.geth-lighthouse.beacon.extraArgs | list | `[]` |  |
| combos.geth-lighthouse.beacon.image.repository | string | `"sigp/lighthouse"` |  |
| combos.geth-lighthouse.beacon.image.tag | string | `"latest"` |  |
| combos.geth-lighthouse.beacon.nodeSelector | object | `{}` |  |
| combos.geth-lighthouse.beacon.resources | object | `{}` |  |
| combos.geth-lighthouse.beacon.tolerations | list | `[]` |  |
| combos.geth-lighthouse.enabled | bool | `true` |  |
| combos.geth-lighthouse.execution.extraArgs[0] | string | `"--cache=8192"` |  |
| combos.geth-lighthouse.execution.extraArgs[1] | string | `"--maxpeers=100"` |  |
| combos.geth-lighthouse.execution.extraArgs[2] | string | `"--http.api=eth,net,engine,admin,web3,debug,txpool"` |  |
| combos.geth-lighthouse.execution.extraArgs[3] | string | `"--ws.api=eth,net,engine,admin,web3,debug,txpool"` |  |
| combos.geth-lighthouse.execution.extraArgs[4] | string | `"--syncmode=snap"` |  |
| combos.geth-lighthouse.execution.image.repository | string | `"ethereum/client-go"` |  |
| combos.geth-lighthouse.execution.image.tag | string | `"stable"` |  |
| combos.geth-lighthouse.execution.nodeSelector | object | `{}` |  |
| combos.geth-lighthouse.execution.resources | object | `{}` |  |
| combos.geth-lighthouse.execution.tolerations | list | `[]` |  |
| combos.geth-lighthouse.replicas | int | `1` |  |
| combos.nethermind-lighthouse.beacon.extraArgs | list | `[]` |  |
| combos.nethermind-lighthouse.beacon.image.repository | string | `"sigp/lighthouse"` |  |
| combos.nethermind-lighthouse.beacon.image.tag | string | `"latest"` |  |
| combos.nethermind-lighthouse.beacon.nodeSelector | object | `{}` |  |
| combos.nethermind-lighthouse.beacon.resources | object | `{}` |  |
| combos.nethermind-lighthouse.beacon.tolerations | list | `[]` |  |
| combos.nethermind-lighthouse.enabled | bool | `true` |  |
| combos.nethermind-lighthouse.execution.extraArgs[0] | string | `"--Pruning.Mode=Hybrid"` |  |
| combos.nethermind-lighthouse.execution.extraArgs[1] | string | `"--JsonRpc.EnabledModules=Eth,Net,Engine,Admin,Subscribe,Web3,Debug,Trace,TxPool"` |  |
| combos.nethermind-lighthouse.execution.extraArgs[2] | string | `"--Network.MaxActivePeers=100"` |  |
| combos.nethermind-lighthouse.execution.image.repository | string | `"nethermind/nethermind"` |  |
| combos.nethermind-lighthouse.execution.image.tag | string | `"latest"` |  |
| combos.nethermind-lighthouse.execution.nodeSelector | object | `{}` |  |
| combos.nethermind-lighthouse.execution.resources | object | `{}` |  |
| combos.nethermind-lighthouse.execution.tolerations | list | `[]` |  |
| combos.nethermind-lighthouse.replicas | int | `1` |  |
| dugtrio.config.health.maxHeadDistance | int | `2` |  |
| dugtrio.config.health.minPeerCount | int | `50` |  |
| dugtrio.config.pool.scheduleAttester | string | `"first"` |  |
| dugtrio.config.pool.scheduleProposal | string | `"first"` |  |
| dugtrio.config.pool.scheduleSyncCommittee | string | `"first"` |  |
| dugtrio.enabled | bool | `true` |  |
| dugtrio.image.repository | string | `"ethpandaops/dugtrio"` |  |
| dugtrio.image.tag | string | `"latest"` |  |
| dugtrio.nodeSelector | object | `{}` |  |
| dugtrio.replicas | int | `2` |  |
| dugtrio.resources.limits.cpu | string | `"2"` |  |
| dugtrio.resources.limits.memory | string | `"2Gi"` |  |
| dugtrio.resources.requests.cpu | string | `"500m"` |  |
| dugtrio.resources.requests.memory | string | `"512Mi"` |  |
| dugtrio.service.port | int | `5052` |  |
| dugtrio.service.type | string | `"ClusterIP"` |  |
| dugtrio.tolerations | list | `[]` |  |
| graffiti | string | `"GalaxyDigital"` |  |
| metrics.enabled | bool | `true` |  |
| metrics.serviceMonitor.enabled | bool | `false` |  |
| metrics.serviceMonitor.interval | string | `"30s"` |  |
| metricsExporter.enabled | bool | `true` |  |
| metricsExporter.image.repository | string | `"ethpandaops/ethereum-metrics-exporter"` |  |
| metricsExporter.image.tag | string | `"latest"` |  |
| metricsExporter.port | int | `9090` |  |
| metricsExporter.resources.limits.cpu | string | `"200m"` |  |
| metricsExporter.resources.limits.memory | string | `"256Mi"` |  |
| metricsExporter.resources.requests.cpu | string | `"50m"` |  |
| metricsExporter.resources.requests.memory | string | `"64Mi"` |  |
| mevBoost.enabled | bool | `true` |  |
| mevBoost.image.repository | string | `"flashbots/mev-boost"` |  |
| mevBoost.image.tag | string | `"latest"` |  |
| mevBoost.nodeSelector | object | `{}` |  |
| mevBoost.relays[0].name | string | `"bloxroute-regulated"` |  |
| mevBoost.relays[0].url | string | `"https://0xb0b07cd0abef743db4260b0ed50619cf6ad4d82064cb4fbec9d3ec530f7c5e6793d9f286c4e082c0244ffb9f2658fe88@bloxroute.regulated.blxrbdn.com"` |  |
| mevBoost.relays[1].name | string | `"bloxroute-max-profit"` |  |
| mevBoost.relays[1].url | string | `"https://0x8b5d2e73e2a3a55c6c87b8b6eb92e0149a125c852751db1422fa951e42a09b82c142c3ea98d0d9930b056a3bc9896b8f@bloxroute.max-profit.blxrbdn.com"` |  |
| mevBoost.relays[2].name | string | `"flashbots"` |  |
| mevBoost.relays[2].url | string | `"https://0xac6e77dfe25ecd6110b8e780608cce0dab71fdd5ebea22a16c0205200f2f8e2e3ad3b71d3499c54ad14d6c21b41a37ae@boost-relay.flashbots.net"` |  |
| mevBoost.relays[3].name | string | `"titan"` |  |
| mevBoost.relays[3].url | string | `"https://0x8c4ed5e24fe5c6ae21018437bde147693f68cda427cd1122cf20819c30eda7ed74f72dece09bb313f2a1855595ab677d@titanrelay.xyz"` |  |
| mevBoost.replicas | int | `2` |  |
| mevBoost.resources.limits.cpu | string | `"1"` |  |
| mevBoost.resources.limits.memory | string | `"1Gi"` |  |
| mevBoost.resources.requests.cpu | string | `"200m"` |  |
| mevBoost.resources.requests.memory | string | `"256Mi"` |  |
| mevBoost.service.port | int | `18550` |  |
| mevBoost.service.type | string | `"ClusterIP"` |  |
| mevBoost.tolerations | list | `[]` |  |
| namespace.create | bool | `false` |  |
| namespace.name | string | `""` |  |
| network | string | `"mainnet"` |  |
| nodeSelector | object | `{}` |  |
| region | string | `"us-east-1"` |  |
| resources.beacon.limits.cpu | string | `"4"` |  |
| resources.beacon.limits.memory | string | `"16Gi"` |  |
| resources.beacon.requests.cpu | string | `"2"` |  |
| resources.beacon.requests.memory | string | `"8Gi"` |  |
| resources.execution.limits.cpu | string | `"8"` |  |
| resources.execution.limits.memory | string | `"32Gi"` |  |
| resources.execution.requests.cpu | string | `"4"` |  |
| resources.execution.requests.memory | string | `"16Gi"` |  |
| serviceAccount.annotations | object | `{}` |  |
| serviceAccount.create | bool | `true` |  |
| storage.beacon.size | string | `"500Gi"` |  |
| storage.className | string | `"gp3"` |  |
| storage.execution.size | string | `"2Ti"` |  |
| suggestedFeeRecipient | string | `"0xeC68CD160F0d8107304d667bf6Ae81394d8f88be"` |  |
| tolerations | list | `[]` |  |

----------------------------------------------
Autogenerated from chart metadata using [helm-docs v1.14.2](https://github.com/norwoodj/helm-docs/releases/v1.14.2)
