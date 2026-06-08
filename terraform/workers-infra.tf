resource "cloudflare_dns_record" "worker_subdomain" {
  for_each = toset(var.worker_subdomains)

  zone_id = local.zone_id
  name    = each.value
  type    = "AAAA"
  content = "100::"
  proxied = true
  comment = "Worker subdomain — attach route in app wrangler.jsonc"
  ttl     = 1
}

resource "cloudflare_workers_kv_namespace" "shared" {
  for_each = toset([
    for title in var.shared_kv_namespaces : title
    if !contains(keys(var.import_kv_namespace_ids), title)
  ])

  account_id = var.account_id
  title      = each.value
}
