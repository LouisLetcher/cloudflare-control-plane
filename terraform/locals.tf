locals {
  zone_id = data.cloudflare_zone.main.id

  # Merge Terraform-managed KV with imported/adopted IDs (Wrangler-created namespaces).
  kv_namespace_ids = merge(
    var.import_kv_namespace_ids,
    { for title, ns in cloudflare_workers_kv_namespace.shared : title => ns.id },
  )

  all_email_locals = distinct(concat(
    [for addr in var.custom_email_addresses : addr.local_part],
    var.enable_dmarc_reports ? ["dmarc"] : [],
    var.enable_tls_reports ? ["tls-report"] : [],
  ))

  email_rules = {
    for local_part in local.all_email_locals :
    local_part => {
      name     = local_part == "dmarc" ? "DMARC aggregate reports" : local_part == "tls-report" ? "TLS report inbox" : try([for a in var.custom_email_addresses : a if a.local_part == local_part][0].name, "Forward ${local_part}")
      worker   = try([for a in var.custom_email_addresses : a if a.local_part == local_part][0].route_to_worker, false)
      priority = try([for a in var.custom_email_addresses : a if a.local_part == local_part][0].priority, 0)
    }
  }

  access_enabled = var.enable_access && length(var.admin_emails) > 0
}
