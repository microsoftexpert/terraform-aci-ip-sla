output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the IP SLA monitoring policy — uni/tn-{tenant}/
    ipslaMonitoringPol-{name}. This is the primary cross-module reference; it is
    also the value this module wires internally into every track member's
    relation_to_monitoring_policy.
  EOT
  value       = aci_ip_sla_monitoring_policy.this.id
}

output "name" {
  description = "The IP SLA monitoring policy name (fvIPSLAMonitoringPol.name)."
  value       = aci_ip_sla_monitoring_policy.this.name
}

output "track_member_dns" {
  description = "Map of track_members key => track member DN (fvTrackMember) for every managed track member."
  value       = { for k, m in aci_ip_sla_track_member.this : k => m.id }
}

output "track_list_dns" {
  description = "Map of track_lists key => track list DN (fvTrackList) for every managed track list — consumed by static-route / next-hop tracking bindings (e.g. in an L3Out)."
  value       = { for k, l in aci_ip_sla_track_list.this : k => l.id }
}
