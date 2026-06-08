resource "cloudflare_dns_record" "apex" {
  count = var.manage_apex_dns ? 1 : 0

  zone_id = local.zone_id
  name    = "@"
  type    = "AAAA"
  content = "100::"
  proxied = var.apex_proxied
  comment = "Managed by cloudflare-control-plane"
  ttl     = 1
}

resource "cloudflare_dns_record" "www" {
  count = var.manage_www_dns ? 1 : 0

  zone_id = local.zone_id
  name    = "www"
  type    = "CNAME"
  content = var.zone_name
  proxied = var.apex_proxied
  ttl     = 1
}

resource "cloudflare_dns_record" "mta_sts" {
  count = var.manage_mta_sts_dns ? 1 : 0

  zone_id = local.zone_id
  name    = "mta-sts"
  type    = "CNAME"
  content = var.zone_name
  proxied = true
  ttl     = 1
}

resource "cloudflare_dns_record" "mta_sts_policy" {
  count = var.manage_mta_sts_dns ? 1 : 0

  zone_id = local.zone_id
  name    = "_mta-sts"
  type    = "TXT"
  content = "v=STSv1; id=${formatdate("YYYYMMDD", timestamp())};"
  ttl     = 3600
}

resource "cloudflare_ruleset" "www_redirect" {
  count   = var.enable_www_redirect ? 1 : 0
  zone_id = local.zone_id
  name    = "Redirect www to apex"
  kind    = "zone"
  phase   = "http_request_dynamic_redirect"

  rules = [{
    action      = "redirect"
    enabled     = true
    description = "Canonical apex"
    expression  = "(http.host eq \"www.${var.zone_name}\")"
    action_parameters = {
      from_value = {
        status_code = 301
        target_url = {
          value = "https://${var.zone_name}$${http.request.uri.path}"
        }
        preserve_query_string = true
      }
    }
  }]
}
