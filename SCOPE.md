# SCOPE.md — terraform-aci-ip-sla

## Design intent

Manage a Cisco ACI **IP SLA monitoring policy** together with the **track members** that probe
reachability against it and the **track lists** that aggregate those members into a single percentage- or
weight-based up/down decision — as one coherent unit. The monitoring policy (`aci_ip_sla_monitoring_policy`,
class `fvIPSLAMonitoringPol`, DN `uni/tn-{name}/ipslaMonitoringPol-{name}`) is the keystone; track members
(`aci_ip_sla_track_member`, class `fvTrackMember`) and track lists (`aci_ip_sla_track_list`, class
`fvTrackList`) are tenant-scoped siblings in the ACI Management Information Tree, but they are meaningless
in isolation from the monitoring policy: every track member's relation to a monitoring policy is a required
field, and this module wires it automatically to the policy it also manages. The parent tenant, and the
Bridge Domain or L3Out each track member probes within, are owned by their own modules and consumed by
reference.

## In scope

- `aci_ip_sla_monitoring_policy.this` — the monitoring policy (single keystone), including its probe type
  (`sla_type`), frequency/threshold/timeout envelope, and its narrower metadata tail (`annotation`,
  `name_alias`, `description` — this resource has no `owner_key`/`owner_tag`/`annotations`/`tags`).
- `aci_ip_sla_track_member.this` — track members, created with `for_each` over a typed `track_members` map
  keyed by name, each bound via the required `relation_to_monitoring_policy` to this module's own keystone.
- `aci_ip_sla_track_list.this` — track lists, created with `for_each` over a typed `track_lists` map keyed
  by name, each aggregating a subset of this module's own track members via the typed
  `relation_to_ip_sla_track_members`.

## Out of scope / consumed by DN

- The parent tenant (`tenant_dn`) — owned by `terraform-aci-tenant`, consumed by every resource in this module.
- The Bridge Domain or L3Out referenced by `track_members[*].scope` — owned by `terraform-aci-bridge-domain` or
  `terraform-aci-l3-outside` and consumed by DN.
- The static-route or next-hop tracking binding that ultimately consumes a track list — owned by the L3Out
  module family and consumes this module's `track_list_dns` output by reference.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `tenant_dn` | string (DN) | terraform-aci-tenant |
| `ip_sla_monitoring_policy` | `object({...})` | caller |
| `track_members[*].scope` | string (DN) | terraform-aci-bridge-domain / terraform-aci-l3-outside |
| `track_members` | `map(object({...}))` | caller |
| `track_lists[*].members` | keys must match `track_members` keys | this module (internal wiring) |
| `track_lists` | `map(object({...}))` | caller |

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **tenant-networking** write privilege) scoped to the tenant's
  security domain, to create/modify the monitoring policy, its track members, and its track lists.
- **Read** on the Bridge Domain or L3Out referenced by each track member's `scope`.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) with the provider configured and authenticated by the caller (never in this
  module); in production, `insecure = false` with proper CA trust.
- APIC 4.1(1i) or later — the minimum release supporting the IP SLA track-list/track-member object model.
- The parent tenant exists.
- Any Bridge Domain or L3Out referenced by a `track_members[*].scope` DN already exists so the provider's
  DN validation passes.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Monitoring policy DN (`uni/tn-{name}/ipslaMonitoringPol-{name}`) | Internal (wired into every track member's `relation_to_monitoring_policy`); audits |
| `name` | Monitoring policy name | composition / audit |
| `track_member_dns` | Map of track member key → track member DN | audits / downstream reference |
| `track_list_dns` | Map of track list key → track list DN | L3Out static-route / next-hop tracking bindings |

## Provider gotchas

- `aci_ip_sla_monitoring_policy` is a classic (SDKv2) resource with a narrower shape than the other two: it
  exposes only the legacy `tenant_dn` attribute (there is no `parent_dn` alternative for this resource), and
  it carries no `owner_key`, `owner_tag`, `annotations`, or `tags` — its metadata tail is limited to
  `annotation` / `name_alias` / `description`.
- `aci_ip_sla_track_list` and `aci_ip_sla_track_member` are migrated (plugin-framework) resources: they are
  wired through the current `parent_dn` attribute, expose typed `{key, value}` `annotations` / `tags` lists,
  `owner_key` / `owner_tag`, and typed `relation_to_*` nested attributes assigned with `=`, not blocks.
- `relation_to_monitoring_policy` on `aci_ip_sla_track_member` is **required**, not optional — this module
  wires it internally to its own keystone, so every track member it creates targets the monitoring policy it
  also manages. There is no supported way, in this module, to create a track member that targets a
  monitoring policy managed elsewhere.
- `relation_to_ip_sla_track_members` entries on `aci_ip_sla_track_list` reference `target_dn` of this
  module's own track members — every key under a `track_lists[*].members` map must exist in
  `var.track_members`, or the resource graph fails to resolve at plan time.
- `track_members[*].scope` is a DN string (Bridge Domain or L3Out), not an enum — the module validates only
  that it looks like a `/BD-` or `/out-` DN segment; the referenced object must actually exist for
  `validate_relation_dn` (provider default `true`) to pass at apply.
- `ip_sla_monitoring_policy.http_uri` is required when `sla_type = "http"`; `sla_port` is required when
  `sla_type = "tcp"` — both enforced by cross-field `validation` blocks at plan time.
- `name` is immutable (force-new) on all three resources — a rename replaces that object.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_ip_sla_monitoring_policy.this`; track
  members and track lists are `for_each` maps keyed by a stable natural key (the object name), never
  `count`.
- Per this suite's secure-by-default convention, the minimal call yields the lightest probe surface — an
  ICMP probe on a conservative 60-second frequency, 900 ms threshold/timeout, and no TCP/HTTP listener
  opened — and creates no track members or track lists until explicitly requested.
- Per this suite's type-is-the-contract convention, every provider numeric-as-string field
  (`sla_frequency`, `threshold`, `timeout`, `request_data_size`, `sla_detect_multiplier`,
  `traffic_class_value`, `type_of_service`, `sla_port`, `percentage_up`/`down`, `weight_up`/`down`) is
  surfaced as Terraform `number` and rendered to the provider's string form in `main.tf`.
- Per this suite's scope convention, all three resources take the same `tenant_dn` and no provider
  configuration — scope is the tenant DN, and authentication is the caller's concern.
