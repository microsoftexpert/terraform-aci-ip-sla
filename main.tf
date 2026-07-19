# ── Keystone: the IP SLA monitoring policy ──────────────────────────────────────
# The IP SLA monitoring policy (fvIPSLAMonitoringPol) defines how reachability
# probes are sent; its id is the Distinguished Name uni/tn-{tenant}/
# ipslaMonitoringPol-{name}. `name` is immutable — a change forces a new policy.
# This resource is a classic (SDKv2) shape in the provider: it exposes only the
# legacy tenant_dn attribute (no parent_dn alternative exists for this resource),
# and carries a narrower metadata tail than the migrated resources below — no
# owner_key/owner_tag and no annotations/tags lists.
resource "aci_ip_sla_monitoring_policy" "this" {
  tenant_dn = var.tenant_dn
  name      = var.ip_sla_monitoring_policy.name

  sla_type     = var.ip_sla_monitoring_policy.sla_type
  http_uri     = var.ip_sla_monitoring_policy.http_uri
  http_version = var.ip_sla_monitoring_policy.http_version

  # Numeric provider fields are exposed as strings by the classic schema; they
  # are surfaced here as `number` for a typed contract and rendered to strings.
  sla_port              = var.ip_sla_monitoring_policy.sla_port == null ? null : tostring(var.ip_sla_monitoring_policy.sla_port)
  request_data_size     = tostring(var.ip_sla_monitoring_policy.request_data_size)
  sla_frequency         = tostring(var.ip_sla_monitoring_policy.sla_frequency)
  sla_detect_multiplier = tostring(var.ip_sla_monitoring_policy.sla_detect_multiplier)
  threshold             = tostring(var.ip_sla_monitoring_policy.threshold)
  timeout               = tostring(var.ip_sla_monitoring_policy.timeout)
  traffic_class_value   = tostring(var.ip_sla_monitoring_policy.traffic_class_value)
  type_of_service       = tostring(var.ip_sla_monitoring_policy.type_of_service)

  # Metadata tail — this resource exposes only annotation / name_alias /
  # description (no owner_key, owner_tag, annotations, or tags).
  annotation  = var.ip_sla_monitoring_policy.annotation
  name_alias  = var.ip_sla_monitoring_policy.name_alias
  description = var.ip_sla_monitoring_policy.description
}

# ── Track members: reachability probes bound to this policy ────────────────────
# One aci_ip_sla_track_member (fvTrackMember) per entry, iterated with for_each
# over a keyed map so inserts/removals never churn the whole set. Each member is
# tenant-scoped (parent_dn = the tenant, the current attribute for this migrated
# resource) and its REQUIRED relation_to_monitoring_policy is wired to this
# module's own keystone — every track member this module creates targets the
# monitoring policy it also manages.
resource "aci_ip_sla_track_member" "this" {
  for_each = var.track_members

  parent_dn              = var.tenant_dn
  name                   = each.key
  destination_ip_address = each.value.destination_ip_address
  scope                  = each.value.scope

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
  owner_key   = each.value.owner_key
  owner_tag   = each.value.owner_tag

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null

  relation_to_monitoring_policy = {
    target_dn = aci_ip_sla_monitoring_policy.this.id
  }
}

# ── Track lists: aggregate this module's own track members ─────────────────────
# One aci_ip_sla_track_list (fvTrackList) per entry, iterated with for_each over
# a keyed map. Each list is tenant-scoped (parent_dn) and its typed
# relation_to_ip_sla_track_members references this module's own track members —
# every key in a track_lists[*].members map must exist in var.track_members.
resource "aci_ip_sla_track_list" "this" {
  for_each = var.track_lists

  parent_dn       = var.tenant_dn
  name            = each.key
  type            = each.value.type
  percentage_down = tostring(each.value.percentage_down)
  percentage_up   = tostring(each.value.percentage_up)
  weight_down     = tostring(each.value.weight_down)
  weight_up       = tostring(each.value.weight_up)

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
  owner_key   = each.value.owner_key
  owner_tag   = each.value.owner_tag

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null

  relation_to_ip_sla_track_members = length(each.value.members) > 0 ? [
    for k, m in each.value.members : {
      target_dn = aci_ip_sla_track_member.this[k].id
      weight    = tostring(m.weight)
    }
  ] : null
}
