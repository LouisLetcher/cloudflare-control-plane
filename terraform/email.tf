resource "cloudflare_email_routing_settings" "main" {
  count = var.manage_email_routing ? 1 : 0

  zone_id = local.zone_id
}

resource "cloudflare_email_routing_address" "destination" {
  count = var.manage_email_routing && var.manage_email_destination_address ? 1 : 0

  account_id = var.account_id
  email      = var.email_destination
}

resource "cloudflare_email_routing_rule" "custom" {
  for_each = var.manage_email_routing ? {
    for local_part, cfg in local.email_rules :
    local_part => cfg
    if !cfg.worker
  } : {}

  zone_id  = local.zone_id
  enabled  = true
  name     = coalesce(each.value.name, "Forward ${each.key}@${var.zone_name}")
  priority = each.value.priority

  matchers = [{
    type  = "literal"
    field = "to"
    value = "${each.key}@${var.zone_name}"
  }]

  actions = [{
    type  = "forward"
    value = [var.email_destination]
  }]

  depends_on = [cloudflare_email_routing_settings.main]
}

resource "cloudflare_email_routing_rule" "to_worker" {
  for_each = var.manage_email_routing ? {
    for local_part, cfg in local.email_rules :
    local_part => cfg
    if cfg.worker && var.enable_email_router_worker
  } : {}

  zone_id  = local.zone_id
  enabled  = true
  name     = "${each.key} → ${var.email_router_worker_name}"
  priority = each.value.priority

  matchers = [{
    type  = "literal"
    field = "to"
    value = "${each.key}@${var.zone_name}"
  }]

  actions = [{
    type  = "worker"
    value = [var.email_router_worker_name]
  }]

  depends_on = [cloudflare_email_routing_settings.main]
}

resource "cloudflare_email_routing_catch_all" "main" {
  count   = var.manage_email_routing && var.enable_catch_all ? 1 : 0
  zone_id = local.zone_id
  name    = "Catch-all to ${var.email_destination}"
  enabled = true

  matchers = [{ type = "all" }]

  actions = [{
    type  = "forward"
    value = [var.email_destination]
  }]

  depends_on = [cloudflare_email_routing_settings.main]
}

resource "cloudflare_dns_record" "dmarc" {
  count = var.manage_dmarc_dns ? 1 : 0

  zone_id = local.zone_id
  name    = "_dmarc"
  type    = "TXT"
  content = var.enable_dmarc_reports ? "v=DMARC1; p=none; rua=mailto:dmarc@${var.zone_name}; pct=100; adkim=s; aspf=s" : "v=DMARC1; p=none; rua=mailto:${var.email_destination}; pct=100; adkim=s; aspf=s"
  ttl     = 3600
}
