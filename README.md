# 💙 Cisco ACI **IP SLA Monitoring** Terraform Module

> Manage a Cisco ACI **IP SLA monitoring policy** together with its **track members** and **track lists** — the tenant-scoped reachability-probe and route-tracking constructs (classes `fvIPSLAMonitoringPol`, `fvTrackMember`, `fvTrackList`) — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-3-2E7D32)

## 🧩 Overview

This module manages an ACI IP SLA monitoring policy together with its track members and track lists as one coherent, secure-by-default unit:

- 📡 **The monitoring policy** (`aci_ip_sla_monitoring_policy.this`) — defines how reachability probes are sent (ICMP, TCP, HTTP, or L2 ping) and the frequency/threshold/timeout envelope that decides whether a probe is healthy, addressed by the Distinguished Name `uni/tn-{tenant}/ipslaMonitoringPol-{name}`.
- 🎯 **Track members** (`aci_ip_sla_track_member.this`, `for_each`) — individual reachability probes against a destination IP within the scope of a Bridge Domain or L3Out, each automatically bound to this module's own monitoring policy.
- 📊 **Track lists** (`aci_ip_sla_track_list.this`, `for_each`) — aggregate a subset of this module's own track members into a single percentage- or weight-based up/down decision, typically consumed by a static-route or next-hop tracking binding elsewhere.
- 🛡️ **A lightweight probe surface by default** — ICMP probes on a conservative 60-second frequency with a 900 ms threshold/timeout; no TCP/HTTP listener is opened, and no track members or lists are created, until explicitly requested.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`, and `description` throughout; track members and track lists additionally carry `owner_key` / `owner_tag` and the `annotations` / `tags` key-value lists.
- 🔑 **Scope, not credentials** — every resource takes the parent tenant DN (`tenant_dn`) as a required input; authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** IP SLA track lists are how ACI decides, in near real time, whether a next hop or an entire L3Out path is still reachable — the decision that drives static-route and policy-based-redirect failover. A monitoring policy with a probe cadence matched to the failure-detection requirement, and track members scoped to the right Bridge Domain or L3Out, is the health-check foundation every route-tracking design depends on.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  tenant["terraform-aci-tenant"]:::sib
  ipsla["terraform-aci-ip-sla (this module)"]:::this
  monpol["aci_ip_sla_monitoring_policy - class fvIPSLAMonitoringPol - DN uni/tn-{t}/ipslaMonitoringPol-{n}"]:::keystone
  trackmem["aci_ip_sla_track_member - class fvTrackMember (for_each)"]:::keystone
  tracklist["aci_ip_sla_track_list - class fvTrackList (for_each)"]:::keystone
  bd["terraform-aci-bridge-domain"]:::sib
  l3out["terraform-aci-l3-outside"]:::sib

  tenant -->|"tenant_dn"| ipsla
  ipsla -->|"manages"| monpol
  ipsla -->|"for_each track_members"| trackmem
  ipsla -->|"for_each track_lists"| tracklist
  trackmem -->|"relation_to_monitoring_policy (required)"| monpol
  tracklist -->|"relation_to_ip_sla_track_members"| trackmem
  bd -->|"track_members[*].scope (by DN)"| trackmem
  l3out -->|"track_members[*].scope (by DN)"| trackmem
  ipsla -->|"track_list_dns"| l3out

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
```

The monitoring policy sits between the tenant (its parent, via `tenant_dn`) and the route-tracking constructs that consume it. Track members probe a Bridge Domain's or an L3Out's reachability and bind back to this module's own monitoring policy; track lists aggregate those members and emit DNs that an L3Out's static-route or next-hop tracking binding consumes by reference.

## 🧬 What this module builds

```mermaid
graph TD
  tdn["tenant_dn (required)"]:::in
  mp["ip_sla_monitoring_policy object"]:::in
  tm["track_members map (for_each)"]:::in
  tl["track_lists map (for_each)"]:::in
  this["aci_ip_sla_monitoring_policy.this (keystone, fvIPSLAMonitoringPol)"]:::this
  member["aci_ip_sla_track_member.this (for_each, fvTrackMember)"]:::this
  list["aci_ip_sla_track_list.this (for_each, fvTrackList)"]:::this
  oid["output: id (monitoring policy DN)"]:::out
  omem["output: track_member_dns (map)"]:::out
  olist["output: track_list_dns (map)"]:::out

  tdn --> this
  mp --> this
  tdn --> member
  tm --> member
  this --> member
  tdn --> list
  tl --> list
  member --> list
  this --> oid
  member --> omem
  list --> olist

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_ip_sla_monitoring_policy` | `this` | 1 (keystone) | The probe definition and frequency/threshold/timeout envelope (`fvIPSLAMonitoringPol`). |
| `aci_ip_sla_track_member` | `this` | 0..N (`for_each` over `track_members`) | A single reachability probe scoped to a Bridge Domain or L3Out (`fvTrackMember`). |
| `aci_ip_sla_track_list` | `this` | 0..N (`for_each` over `track_lists`) | Aggregates track members into an up/down decision (`fvTrackList`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | Tenant-scoped — requires a parent `tenant_dn`. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`ip_sla_monitoring_policy.name`, and every `track_members` / `track_lists` map key (rendered as `name`), are immutable.** Changing any of them forces replacement of that object.
- ⚠️ **The monitoring policy is a classic (SDKv2) resource wired through `tenant_dn`, not `parent_dn`.** Unlike the bridge-domain family, `aci_ip_sla_monitoring_policy` exposes no `parent_dn` alternative in the live schema — `tenant_dn` is the only, current way to set its parent, so this module uses it directly rather than treating it as deprecated.
- ℹ️ **`aci_ip_sla_track_list` and `aci_ip_sla_track_member` are migrated (plugin-framework) resources.** They are wired through the current `parent_dn` attribute, expose typed `{key, value}` `annotations` / `tags` lists and `owner_key` / `owner_tag`, and their `relation_to_*` attributes are typed nested objects assigned with `=`, not HCL `block {}` stanzas.
- ⚠️ **`relation_to_monitoring_policy` on a track member is required, not optional.** This module wires it internally to its own keystone — every track member created here targets the monitoring policy this module also manages; there is no input to point a track member at a monitoring policy owned elsewhere.
- ⚠️ **`relation_to_ip_sla_track_members` entries must reference this module's own track members.** Every key under a `track_lists[*].members` map must also exist in `track_members`, or the resource graph fails to resolve `aci_ip_sla_track_member.this[k]` at plan time.
- ℹ️ **`track_members[*].scope` is a DN string, not an enum.** It names the Bridge Domain (`.../BD-{name}`) or L3Out (`.../out-{name}`) the member tracks reachability within; the module validates only the DN shape, not that the object exists (that is a live, apply-time check).
- ⚠️ **`http_uri` is required when `sla_type = "http"`; `sla_port` is required when `sla_type = "tcp"`.** Both are enforced with cross-field `validation` blocks at plan time — mismatched combinations fail before `apply`.
- ℹ️ **Numeric-as-string provider fields are surfaced as `number`.** `sla_frequency`, `threshold`, `timeout`, `request_data_size`, `sla_detect_multiplier`, `traffic_class_value`, `type_of_service`, `sla_port`, `percentage_up`/`percentage_down`, and `weight_up`/`weight_down` are all typed `number` in this module and rendered to the provider's string form in `main.tf`.
- ⚠️ **`validate_relation_dn` (provider default `true`)** fails apply if `track_members[*].scope` names a Bridge Domain/L3Out that does not exist, or if a track list's member aggregation points at a track member that has not been created.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / modify the monitoring policy, its track members, and its track lists:** the `tenant-admin` role (or a custom role with **tenant-networking** write privilege), scoped to the tenant's own security domain.
- **Referenced Bridge Domain / L3Out:** **read** privilege on each object named in `track_members[*].scope`.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller. In production, set `insecure = false` with proper CA trust — the provider's own default (`insecure = true`) is not a safe steady state.
- APIC **4.1(1i) or later** — the minimum release supporting the IP SLA track-list/track-member object model.
- The parent tenant (`tenant_dn`) already exists.
- Any Bridge Domain or L3Out named in `track_members[*].scope` already exists (or is created in the same apply) so the provider's DN validation passes.

## 📁 Module Structure

```
terraform-aci-ip-sla/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # tenant_dn + ip_sla_monitoring_policy object + track_members/track_lists maps
├── main.tf          # aci_ip_sla_monitoring_policy.this (keystone) + track_member/track_list for_each children
├── outputs.tf       # id (the monitoring policy DN) first, then name, track_member_dns, track_list_dns
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn                = module.tenant.id # from terraform-aci-tenant
  ip_sla_monitoring_policy = { name = "core-icmp-probe" }
}

output "ip_sla_monitoring_policy_dn" {
  value = module.ip_sla.id
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `tenant_dn` | string (DN) | terraform-aci-tenant |
| `ip_sla_monitoring_policy` | `object({...})` | caller (name + probe type + frequency/threshold/timeout envelope) |
| `track_members` | `map(object({...}))` | caller; `scope` sourced from terraform-aci-bridge-domain / terraform-aci-l3-outside |
| `track_lists` | `map(object({...}))` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Monitoring policy DN (`uni/tn-{tenant}/ipslaMonitoringPol-{name}`) — primary reference | Internal (every track member's relation); audits |
| `name` | Monitoring policy name | composition / audit |
| `track_member_dns` | Map of track member key → track member DN | audits / downstream reference |
| `track_list_dns` | Map of track list key → track list DN | L3Out static-route / next-hop tracking bindings |

## 📚 Example Library

<details><summary><strong>1 · Minimal — an ICMP monitoring policy with secure defaults</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn                = module.tenant.id
  ip_sla_monitoring_policy = { name = "core-icmp-probe" }
}
```

> 💡 The minimal call creates only the monitoring policy: an ICMP probe on a 60-second frequency with a 900 ms threshold/timeout. No track members or track lists are created yet.
</details>

<details><summary><strong>2 · A faster failure-detection cadence</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn = module.tenant.id
  ip_sla_monitoring_policy = {
    name                  = "fast-failover-probe"
    sla_frequency         = 5
    sla_detect_multiplier = 2
    threshold             = 200
    timeout               = 200
  }
}
```

> ⚠️ A short `sla_frequency` and low `sla_detect_multiplier` detect failures faster but generate more probe traffic and are more sensitive to transient loss — tune against the actual failure-detection requirement, not reflexively.
</details>

<details><summary><strong>3 · A TCP probe</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn = module.tenant.id
  ip_sla_monitoring_policy = {
    name     = "tcp-app-probe"
    sla_type = "tcp"
    sla_port = 443
  }
}
```

> ℹ️ `sla_port` is required when `sla_type = "tcp"` — the module enforces this with a plan-time validation rather than letting an incomplete configuration reach `apply`.
</details>

<details><summary><strong>4 · An HTTP probe</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn = module.tenant.id
  ip_sla_monitoring_policy = {
    name         = "http-health-probe"
    sla_type     = "http"
    http_uri     = "/healthz"
    http_version = "HTTP/1.1"
  }
}
```

> ℹ️ `http_uri` is required when `sla_type = "http"`. `http_version` defaults to `HTTP/1.0`; set `HTTP/1.1` explicitly for targets that require keep-alive semantics.
</details>

<details><summary><strong>5 · An L2 ping probe</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn = module.tenant.id
  ip_sla_monitoring_policy = {
    name     = "l2-adjacency-probe"
    sla_type = "l2ping"
  }
}
```

> ℹ️ `l2ping` probes L2 adjacency rather than L3 reachability — useful for tracking a directly-connected next hop without depending on routing.
</details>

<details><summary><strong>6 · A single track member scoped to a bridge domain</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn                = module.tenant.id
  ip_sla_monitoring_policy = { name = "core-icmp-probe" }

  track_members = {
    "app-bd-gateway-peer" = {
      destination_ip_address = "10.0.1.254"
      scope                   = module.bridge_domain.id
    }
  }
}
```

> 💡 `track_members` is a map keyed by a stable natural key — here a descriptive member name — so adding a second member later never disturbs this one's address in state. The member's `relation_to_monitoring_policy` is wired automatically to this module's own keystone.
</details>

<details><summary><strong>7 · Multiple track members across an L3Out's next hops</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn                = module.tenant.id
  ip_sla_monitoring_policy = { name = "internet-l3out-probe" }

  track_members = {
    "isp-primary-next-hop"   = { destination_ip_address = "198.51.100.1", scope = module.l3out.id }
    "isp-secondary-next-hop" = { destination_ip_address = "198.51.100.9", scope = module.l3out.id }
  }
}
```

> ℹ️ Each map entry becomes its own `aci_ip_sla_track_member` under the tenant via `for_each` — order-independent, and safe to add or remove members without touching the others.
</details>

<details><summary><strong>8 · A percentage-based track list over two members</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn                = module.tenant.id
  ip_sla_monitoring_policy = { name = "internet-l3out-probe" }

  track_members = {
    "isp-primary-next-hop"   = { destination_ip_address = "198.51.100.1", scope = module.l3out.id }
    "isp-secondary-next-hop" = { destination_ip_address = "198.51.100.9", scope = module.l3out.id }
  }

  track_lists = {
    "internet-path-health" = {
      type            = "percentage"
      percentage_up   = 50
      percentage_down = 0
      members = {
        "isp-primary-next-hop"   = {}
        "isp-secondary-next-hop" = {}
      }
    }
  }
}
```

> ⚠️ Every key under `track_lists[*].members` must exist in `track_members` — the module wires `relation_to_ip_sla_track_members` by looking up each key in this module's own `aci_ip_sla_track_member` resources.
</details>

<details><summary><strong>9 · A weight-based track list favoring a primary path</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn                = module.tenant.id
  ip_sla_monitoring_policy = { name = "internet-l3out-probe" }

  track_members = {
    "isp-primary-next-hop"   = { destination_ip_address = "198.51.100.1", scope = module.l3out.id }
    "isp-secondary-next-hop" = { destination_ip_address = "198.51.100.9", scope = module.l3out.id }
  }

  track_lists = {
    "internet-path-health" = {
      type        = "weight"
      weight_up   = 20
      weight_down = 0
      members = {
        "isp-primary-next-hop"   = { weight = 20 }
        "isp-secondary-next-hop" = { weight = 10 }
      }
    }
  }
}
```

> ℹ️ In weight mode, each member contributes its own `weight` toward the list's total; `weight_up` sets the total weight required to declare the list up.
</details>

<details><summary><strong>10 · User metadata via the annotations and tags lists</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn                = module.tenant.id
  ip_sla_monitoring_policy = { name = "core-icmp-probe" }

  track_members = {
    "app-bd-gateway-peer" = {
      destination_ip_address = "10.0.1.254"
      scope                   = module.bridge_domain.id
      annotations             = { "cost-center" = "CC-4021", "environment" = "production" }
      tags                    = { "tier" = "gold" }
    }
  }
}
```

> ℹ️ `annotations` and `tags` are given as ergonomic `{ key = value }` maps and rendered as the ACI `tagAnnotation` / `tagTag` `{key, value}` lists — available on `track_members` and `track_lists`, not on the monitoring policy itself (its schema has no such lists).
</details>

<details><summary><strong>11 · Ownership and correlation keys</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn                = module.tenant.id
  ip_sla_monitoring_policy = { name = "core-icmp-probe" }

  track_members = {
    "app-bd-gateway-peer" = {
      destination_ip_address = "10.0.1.254"
      scope                   = module.bridge_domain.id
      owner_key               = "cmdb-9931"
      owner_tag               = "provisioned-by-network-automation"
    }
  }
}
```

> ℹ️ `owner_key` / `owner_tag` let external systems correlate a track member with their own records — neither carries security posture. These fields exist on `track_members` and `track_lists`, not on the monitoring policy.
</details>

<details><summary><strong>12 · GUI alias and description on the monitoring policy</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn = module.tenant.id
  ip_sla_monitoring_policy = {
    name        = "core-icmp-probe"
    name_alias  = "Core-ICMP-Probe"
    description = "Baseline ICMP reachability probe for tenant route tracking"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN.
</details>

<details><summary><strong>13 · A fully-specified policy (probe tuning + members + list combined)</strong></summary>

```hcl
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn = module.tenant.id
  ip_sla_monitoring_policy = {
    name                  = "internet-l3out-probe"
    sla_type              = "icmp"
    sla_frequency         = 10
    sla_detect_multiplier = 3
    threshold             = 500
    timeout               = 500
    description           = "Internet L3Out next-hop health probe"
  }

  track_members = {
    "isp-primary-next-hop"   = { destination_ip_address = "198.51.100.1", scope = module.l3out.id }
    "isp-secondary-next-hop" = { destination_ip_address = "198.51.100.9", scope = module.l3out.id }
  }

  track_lists = {
    "internet-path-health" = {
      type          = "percentage"
      percentage_up = 50
      members = {
        "isp-primary-next-hop"   = {}
        "isp-secondary-next-hop" = {}
      }
    }
  }
}
```

</details>

<details><summary><strong>14 · Many monitoring policies from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  ip_sla_policies = {
    "core-icmp-probe"     = { name = "core-icmp-probe" }
    "internet-l3out-probe" = { name = "internet-l3out-probe", sla_frequency = 10 }
  }
}

module "ip_sla" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"
  for_each = local.ip_sla_policies

  tenant_dn                = module.tenant.id
  ip_sla_monitoring_policy = each.value
}

output "ip_sla_policy_dns" {
  value = { for k, m in module.ip_sla : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` at the caller level to manage a fleet of monitoring policies from a single, auditable map.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → bridge domain → IP SLA → L3Out route tracking</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The tenant — the root everything nests under.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

# 2) A VRF and bridge domain — the L2/L3 construct this policy tracks reachability within.
module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "core-vrf" }
}

module "bridge_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-bridge-domain.git?ref=v1.0.0"

  tenant_dn = module.tenant.id
  bridge_domain = {
    name            = "app-bd"
    relation_to_vrf = { vrf_name = module.vrf.name }
  }
  subnets = {
    "10.0.1.1/24" = { ip = "10.0.1.1/24", preferred = true }
  }
}

# 3) This module: a monitoring policy with a track member scoped to the bridge domain,
#    aggregated into a track list.
module "ip_sla" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-ip-sla.git?ref=v1.0.0"

  tenant_dn                = module.tenant.id
  ip_sla_monitoring_policy = { name = "app-bd-gateway-probe", sla_frequency = 10 }

  track_members = {
    "app-bd-gateway-peer" = {
      destination_ip_address = "10.0.1.254"
      scope                   = module.bridge_domain.id
    }
  }

  track_lists = {
    "app-bd-gateway-health" = {
      type          = "percentage"
      percentage_up = 100
      members = {
        "app-bd-gateway-peer" = {}
      }
    }
  }
}

# 4) An L3Out consumes the track list DN for its static-route / next-hop tracking (from
#    the l3-outside module family).
module "l3out" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-l3-outside.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  l3_outside = {
    name              = "internet-l3out"
    track_list_dn     = module.ip_sla.track_list_dns["app-bd-gateway-health"]
  }
}

output "ip_sla_policy_dn"  { value = module.ip_sla.id }
output "track_list_dns"    { value = module.ip_sla.track_list_dns }
```

> 🏗️ One tenant and one bridge domain in; a tuned reachability probe and an aggregated track list out — the L3Out module consumes `module.ip_sla.track_list_dns` purely by reference. This module is the health-check layer between the forwarding plane and the route-tracking decision that depends on it.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `tenant_dn` | `string` | ✅ | — | Parent tenant DN (`uni/tn-{name}`); wired to the monitoring policy's `tenant_dn` and the track objects' `parent_dn`. |
| `ip_sla_monitoring_policy` | `object({...})` | ✅ | — | The monitoring policy: name, probe type, and frequency/threshold/timeout envelope. |
| `track_members` | `map(object({...}))` | ➖ | `{}` | Track members probing a destination IP, keyed by a stable natural key. |
| `track_lists` | `map(object({...}))` | ➖ | `{}` | Track lists aggregating this module's own track members, keyed by a stable natural key. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "tenant_dn" {
  type = string
  # validation: must match ^uni/tn- (a tenant DN)
}

variable "ip_sla_monitoring_policy" {
  type = object({
    name                  = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    sla_type              = optional(string, "icmp")                   # http | icmp | l2ping | tcp
    http_uri              = optional(string, null)                     # REQUIRED when sla_type = "http"
    http_version          = optional(string, "HTTP/1.0")                # HTTP/1.0 | HTTP/1.1
    sla_port              = optional(number, null)                     # REQUIRED when sla_type = "tcp"; 1-65535
    request_data_size     = optional(number, 28)                       # 0-17512 bytes
    sla_frequency         = optional(number, 60)                       # 1-300 seconds
    sla_detect_multiplier = optional(number, 3)                        # 1-100
    threshold             = optional(number, 900)                      # 0-604800000 ms
    timeout               = optional(number, 900)                      # 0-604800000 ms
    traffic_class_value   = optional(number, 0)                        # 0-255
    type_of_service       = optional(number, 0)                        # 0-255
    annotation            = optional(string, "orchestrator:terraform") # ACI annotation marker
    name_alias            = optional(string, null)                     # GUI display alias
    description           = optional(string, null)                     # Free-form description
  })
  # validations: name length/charset; sla_type/http_version enums; http_uri/sla_port
  # cross-field requirements; every numeric field's documented range
}

variable "track_members" {
  type = map(object({
    destination_ip_address = string                                     # REQUIRED
    scope                   = string                                     # REQUIRED. DN of a Bridge Domain (/BD-) or L3Out (/out-)
    annotation              = optional(string, "orchestrator:terraform")
    name_alias              = optional(string, null)
    description              = optional(string, null)
    owner_key                = optional(string, null)
    owner_tag                = optional(string, null)
    annotations              = optional(map(string), {})
    tags                     = optional(map(string), {})
  }))
  default = {}
  # validations: key length/charset; scope DN shape (/BD- or /out-)
}

variable "track_lists" {
  type = map(object({
    type            = optional(string, "percentage")            # percentage | weight
    percentage_down = optional(number, 0)
    percentage_up   = optional(number, 1)
    weight_down     = optional(number, 0)
    weight_up       = optional(number, 1)
    annotation      = optional(string, "orchestrator:terraform")
    name_alias      = optional(string, null)
    description     = optional(string, null)
    owner_key       = optional(string, null)
    owner_tag       = optional(string, null)
    annotations     = optional(map(string), {})
    tags            = optional(map(string), {})
    members = optional(map(object({
      weight = optional(number, 10)                             # keys must match track_members keys
    })), {})
  }))
  default = {}
  # validations: key length/charset; type enum
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Monitoring policy Distinguished Name (`uni/tn-{tenant}/ipslaMonitoringPol-{name}`) | Primary cross-module reference; also wired internally into every track member's relation. |
| `name` | Monitoring policy name | For composition / audit. |
| `track_member_dns` | Map of track member key → track member DN | For downstream reference / audit. |
| `track_list_dns` | Map of track list key → track list DN | Pass to an L3Out's static-route / next-hop tracking binding. |

## 🧠 Architecture Notes

- **One keystone, two for_each children.** `aci_ip_sla_monitoring_policy.this` is the keystone; `aci_ip_sla_track_member.this` and `aci_ip_sla_track_list.this` are each iterated with `for_each` over their respective typed maps, keyed by name — never `count`.
- **Mixed migrated/classic shapes in one module.** The monitoring policy is a classic (SDKv2) resource wired through `tenant_dn` (its only parent attribute); the track list and track member are migrated (plugin-framework) resources wired through `parent_dn`, with typed `annotations` / `tags` lists and `relation_to_*` nested attributes.
- **Inverted relation direction.** Unlike a typical composite where the keystone holds `relation_to_*` pointers out to its children, here each **track member** holds the (required) relation back to the keystone monitoring policy — this module satisfies that requirement automatically by wiring `relation_to_monitoring_policy.target_dn = aci_ip_sla_monitoring_policy.this.id` on every track member it creates.
- **Cross-child reference.** Track lists reference track members by key through `aci_ip_sla_track_member.this[k].id` — the `members` map on each track list must use keys present in `track_members`.
- **Numeric ergonomics.** Every numeric-as-string provider field (`sla_frequency`, `threshold`, `timeout`, `request_data_size`, `sla_detect_multiplier`, `traffic_class_value`, `type_of_service`, `sla_port`, `percentage_up`/`down`, `weight_up`/`down`) is surfaced as Terraform `number` and rendered with `tostring()` in `main.tf`.
- **Null-when-empty for lists.** `annotations` / `tags` on track members and track lists are passed as `null` (not an empty list) when the caller supplies none, so the module never fights provider-computed state.
- **Secure by default.** The minimal call yields an ICMP probe on a conservative cadence and creates no track members or lists — nothing is monitored, and no TCP/HTTP probe surface is opened, until explicitly configured.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `ip_sla_monitoring_policy.sla_type` | `icmp` — the lightest probe surface, no listener opened | Set `"tcp"` or `"http"` for application-aware probing (requires `sla_port` / `http_uri`). |
| `ip_sla_monitoring_policy.sla_frequency` / `threshold` / `timeout` | `60` s / `900` ms / `900` ms — conservative, low-overhead cadence | Lower for faster failure detection; weigh against probe traffic and false-positive risk. |
| `track_members` / `track_lists` | `{}` — nothing tracked until explicitly configured | Add entries to begin probing and aggregating reachability. |
| `ip_sla_monitoring_policy.annotation` (and per-child `annotation`) | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker; do not blank it. |
| `annotations` / `tags` (track members, track lists) | `{}` — no user metadata, no spurious diffs | Populate the maps explicitly. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — this module carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `ip_sla_monitoring_policy`, `track_members`, and `track_lists` object types, runs the enum/range/cross-field validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of `track_members[*].scope` and the internally-wired `relation_to_monitoring_policy` / `relation_to_ip_sla_track_members` (server-side `validate_relation_dn`), APIC-side name-collision checks, live probe behavior, and the computed DNs returned as `id` / `track_member_dns` / `track_list_dns`.

## 💬 Example Output

```text
$ terraform output
id               = "uni/tn-core-prod/ipslaMonitoringPol-app-bd-gateway-probe"
name             = "app-bd-gateway-probe"
track_member_dns = {
  "app-bd-gateway-peer" = "uni/tn-core-prod/trackmember-app-bd-gateway-peer"
}
track_list_dns = {
  "app-bd-gateway-health" = "uni/tn-core-prod/tracklist-app-bd-gateway-health"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `ip_sla_monitoring_policy.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `... may contain only letters, digits, and the characters _ . : -` | A name or map key has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `ip_sla_monitoring_policy.http_uri is required when sla_type = "http"` | `sla_type = "http"` without `http_uri` | Set `http_uri` to the path being probed. |
| `ip_sla_monitoring_policy.sla_port is required when sla_type = "tcp"` | `sla_type = "tcp"` without `sla_port` | Set `sla_port` to the TCP port being probed. |
| `... must be one of: http, icmp, l2ping, tcp` (or similar enum error) | An enum field is outside its closed set | Use one of the documented values for that field. |
| Plan fails with an invalid index on `aci_ip_sla_track_member.this[...]` | A `track_lists[*].members` key does not exist in `track_members` | Ensure every member key referenced by a track list is also a key in `track_members`. |
| Apply fails validating `track_members[*].scope` | The referenced Bridge Domain or L3Out does not exist | Create the referenced object first (or in the same apply); do not disable `validate_relation_dn`. |
| Changing a `name` (or a `track_members`/`track_lists` map key) wants to destroy/recreate the object | `name` is immutable (force-new) on all three resources | Treat a rename as a migration. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_ip_sla_monitoring_policy`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/ip_sla_monitoring_policy)
- Cisco ACI provider — [`aci_ip_sla_track_list`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/ip_sla_track_list)
- Cisco ACI provider — [`aci_ip_sla_track_member`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/ip_sla_track_member)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — classes `fvIPSLAMonitoringPol`, `fvTrackMember`, `fvTrackList`.
- Sibling modules: `terraform-aci-tenant`, `terraform-aci-bridge-domain`, `terraform-aci-l3-outside`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
