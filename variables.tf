variable "tenant_dn" {
  type        = string
  description = <<-EOT
    Distinguished Name (DN) of the parent tenant this IP SLA policy and its track
    objects are created under (e.g. module.tenant.id, DN format uni/tn-{name}).
    Required — the monitoring policy, track members, and track lists are all
    tenant-scoped objects (class fvTenant is their common parent).
  EOT

  validation {
    condition     = can(regex("^uni/tn-", var.tenant_dn))
    error_message = "tenant_dn must be a tenant DN of the form uni/tn-{name}."
  }
}

variable "ip_sla_monitoring_policy" {
  description = <<-EOT
    The IP SLA monitoring policy to manage (resource aci_ip_sla_monitoring_policy,
    class fvIPSLAMonitoringPol, DN uni/tn-{name}/ipslaMonitoringPol-{name}).

    An IP SLA monitoring policy defines how reachability probes are sent (ICMP,
    TCP, HTTP, or L2 ping) and the frequency/timeout/threshold envelope that
    decides whether a probe is healthy. Track members (in the `track_members`
    input) bind to this policy by relation and inherit its probe behavior. The
    minimal call (only `name`) produces the safe, lightweight default: an ICMP
    probe on a conservative 60-second frequency with a 900 ms threshold/timeout —
    no TCP/HTTP probe surface is opened unless explicitly requested.

    object({
      name                   = string                                    # REQUIRED. Policy name; immutable — a change forces replacement. 1-64 chars.
      sla_type               = optional(string, "icmp")                  # http | icmp | l2ping | tcp. ICMP (least probe surface) by default.
      http_uri               = optional(string, null)                    # URI probed when sla_type = "http". REQUIRED when sla_type = "http".
      http_version           = optional(string, "HTTP/1.0")              # HTTP/1.0 | HTTP/1.1. Only meaningful when sla_type = "http".
      sla_port               = optional(number, null)                    # TCP port probed when sla_type = "tcp" (1-65535). REQUIRED when sla_type = "tcp".
      request_data_size      = optional(number, 28)                      # Probe payload size in bytes, 0-17512.
      sla_frequency          = optional(number, 60)                      # Seconds between probes, 1-300.
      sla_detect_multiplier  = optional(number, 3)                       # Consecutive missed probes before declaring down, 1-100.
      threshold              = optional(number, 900)                     # Round-trip threshold in milliseconds, 0-604800000.
      timeout                = optional(number, 900)                     # Probe timeout in milliseconds, 0-604800000.
      traffic_class_value    = optional(number, 0)                       # DSCP/traffic-class value stamped on probes, 0-255.
      type_of_service        = optional(number, 0)                       # Legacy ToS value stamped on probes, 0-255.
      annotation             = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias             = optional(string, null)                    # Display alias shown in the APIC GUI.
      description            = optional(string, null)                    # Free-form description.
    })
  EOT

  type = object({
    name                  = string
    sla_type              = optional(string, "icmp")
    http_uri              = optional(string, null)
    http_version          = optional(string, "HTTP/1.0")
    sla_port              = optional(number, null)
    request_data_size     = optional(number, 28)
    sla_frequency         = optional(number, 60)
    sla_detect_multiplier = optional(number, 3)
    threshold             = optional(number, 900)
    timeout               = optional(number, 900)
    traffic_class_value   = optional(number, 0)
    type_of_service       = optional(number, 0)
    annotation            = optional(string, "orchestrator:terraform")
    name_alias            = optional(string, null)
    description           = optional(string, null)
  })

  validation {
    condition     = length(var.ip_sla_monitoring_policy.name) >= 1 && length(var.ip_sla_monitoring_policy.name) <= 64
    error_message = "ip_sla_monitoring_policy.name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.ip_sla_monitoring_policy.name))
    error_message = "ip_sla_monitoring_policy.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
  validation {
    condition     = contains(["http", "icmp", "l2ping", "tcp"], var.ip_sla_monitoring_policy.sla_type)
    error_message = "ip_sla_monitoring_policy.sla_type must be one of: http, icmp, l2ping, tcp."
  }
  validation {
    condition     = contains(["HTTP/1.0", "HTTP/1.1"], var.ip_sla_monitoring_policy.http_version)
    error_message = "ip_sla_monitoring_policy.http_version must be one of: HTTP/1.0, HTTP/1.1."
  }
  validation {
    condition     = var.ip_sla_monitoring_policy.sla_type != "http" || var.ip_sla_monitoring_policy.http_uri != null
    error_message = "ip_sla_monitoring_policy.http_uri is required when sla_type = \"http\"."
  }
  validation {
    condition     = var.ip_sla_monitoring_policy.sla_type != "tcp" || var.ip_sla_monitoring_policy.sla_port != null
    error_message = "ip_sla_monitoring_policy.sla_port is required when sla_type = \"tcp\"."
  }
  validation {
    condition     = var.ip_sla_monitoring_policy.sla_port == null || (var.ip_sla_monitoring_policy.sla_port >= 1 && var.ip_sla_monitoring_policy.sla_port <= 65535)
    error_message = "ip_sla_monitoring_policy.sla_port must be between 1 and 65535."
  }
  validation {
    condition     = var.ip_sla_monitoring_policy.request_data_size >= 0 && var.ip_sla_monitoring_policy.request_data_size <= 17512
    error_message = "ip_sla_monitoring_policy.request_data_size must be between 0 and 17512."
  }
  validation {
    condition     = var.ip_sla_monitoring_policy.sla_frequency >= 1 && var.ip_sla_monitoring_policy.sla_frequency <= 300
    error_message = "ip_sla_monitoring_policy.sla_frequency must be between 1 and 300 (seconds)."
  }
  validation {
    condition     = var.ip_sla_monitoring_policy.sla_detect_multiplier >= 1 && var.ip_sla_monitoring_policy.sla_detect_multiplier <= 100
    error_message = "ip_sla_monitoring_policy.sla_detect_multiplier must be between 1 and 100."
  }
  validation {
    condition     = var.ip_sla_monitoring_policy.threshold >= 0 && var.ip_sla_monitoring_policy.threshold <= 604800000
    error_message = "ip_sla_monitoring_policy.threshold must be between 0 and 604800000 (milliseconds)."
  }
  validation {
    condition     = var.ip_sla_monitoring_policy.timeout >= 0 && var.ip_sla_monitoring_policy.timeout <= 604800000
    error_message = "ip_sla_monitoring_policy.timeout must be between 0 and 604800000 (milliseconds)."
  }
  validation {
    condition     = var.ip_sla_monitoring_policy.traffic_class_value >= 0 && var.ip_sla_monitoring_policy.traffic_class_value <= 255
    error_message = "ip_sla_monitoring_policy.traffic_class_value must be between 0 and 255."
  }
  validation {
    condition     = var.ip_sla_monitoring_policy.type_of_service >= 0 && var.ip_sla_monitoring_policy.type_of_service <= 255
    error_message = "ip_sla_monitoring_policy.type_of_service must be between 0 and 255."
  }
}

variable "track_members" {
  description = <<-EOT
    IP SLA track members in this tenant (resource aci_ip_sla_track_member, class
    fvTrackMember, DN uni/tn-{name}/trackmember-{name}), as a map keyed by a
    stable natural key — the track member name. Each track member probes a
    destination IP address in the scope of a Bridge Domain or L3Out and is
    automatically bound, via the required relation_to_monitoring_policy, to this
    module's own `ip_sla_monitoring_policy` keystone. Empty (the default)
    creates no track members.

    map(object({
      destination_ip_address = string                                     # REQUIRED. The IP address probed by this track member.
      scope                   = string                                     # REQUIRED. DN of the Bridge Domain (.../BD-{name}) or L3Out (.../out-{name}) this member tracks within.
      annotation              = optional(string, "orchestrator:terraform") # ACI annotation marker.
      name_alias              = optional(string, null)                    # Display alias shown in the APIC GUI.
      description              = optional(string, null)                    # Free-form description.
      owner_key                = optional(string, null)                    # Client correlation key.
      owner_tag                = optional(string, null)                    # Client correlation tag.
      annotations              = optional(map(string), {})                 # tagAnnotation {key,value} pairs as a {key = value} map.
      tags                     = optional(map(string), {})                 # tagTag {key,value} pairs as a {key = value} map.
    }))
  EOT

  type = map(object({
    destination_ip_address = string
    scope                  = string
    annotation             = optional(string, "orchestrator:terraform")
    name_alias             = optional(string, null)
    description            = optional(string, null)
    owner_key              = optional(string, null)
    owner_tag              = optional(string, null)
    annotations            = optional(map(string), {})
    tags                   = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, m in var.track_members : length(k) >= 1 && length(k) <= 64 && can(regex("^[a-zA-Z0-9_.:-]+$", k))
    ])
    error_message = "Every track_members key must be 1-64 characters using only letters, digits, and the characters _ . : - (ACI naming rules)."
  }
  validation {
    condition = alltrue([
      for k, m in var.track_members : can(regex("/(BD|out)-", m.scope))
    ])
    error_message = "Every track_members[*].scope must be the DN of a Bridge Domain (containing /BD-) or an L3Out (containing /out-)."
  }
}

variable "track_lists" {
  description = <<-EOT
    IP SLA track lists in this tenant (resource aci_ip_sla_track_list, class
    fvTrackList, DN uni/tn-{name}/tracklist-{name}), as a map keyed by a stable
    natural key — the track list name. A track list aggregates one or more of
    this module's own `track_members` (referenced by their map key in
    `members`) into a single percentage- or weight-based up/down decision,
    typically consumed by a static-route or next-hop tracking binding owned by
    another module. Empty (the default) creates no track lists.

    map(object({
      type            = optional(string, "percentage")                  # percentage | weight. Percentage-based aggregation by default.
      percentage_down = optional(number, 0)                              # Down threshold percentage (used when type = "percentage").
      percentage_up   = optional(number, 1)                              # Up threshold percentage; must exceed percentage_down.
      weight_down     = optional(number, 0)                              # Down threshold weight (used when type = "weight").
      weight_up       = optional(number, 1)                              # Up threshold weight; must exceed weight_down.
      annotation      = optional(string, "orchestrator:terraform")       # ACI annotation marker.
      name_alias      = optional(string, null)                          # Display alias shown in the APIC GUI.
      description     = optional(string, null)                          # Free-form description.
      owner_key       = optional(string, null)                          # Client correlation key.
      owner_tag       = optional(string, null)                          # Client correlation tag.
      annotations     = optional(map(string), {})                       # tagAnnotation {key,value} pairs as a {key = value} map.
      tags            = optional(map(string), {})                       # tagTag {key,value} pairs as a {key = value} map.
      members = optional(map(object({                                   # Track members (by track_members map key) aggregated into this list.
        weight = optional(number, 10)                                   # Weight contributed by this member (used when type = "weight").
      })), {})
    }))
  EOT

  type = map(object({
    type            = optional(string, "percentage")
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
      weight = optional(number, 10)
    })), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, l in var.track_lists : length(k) >= 1 && length(k) <= 64 && can(regex("^[a-zA-Z0-9_.:-]+$", k))
    ])
    error_message = "Every track_lists key must be 1-64 characters using only letters, digits, and the characters _ . : - (ACI naming rules)."
  }
  validation {
    condition = alltrue([
      for k, l in var.track_lists : contains(["percentage", "weight"], l.type)
    ])
    error_message = "Every track_lists[*].type must be one of: percentage, weight."
  }
}
