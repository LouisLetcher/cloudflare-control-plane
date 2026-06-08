check "waf_custom_ruleset_exclusive" {
  assert {
    condition     = !(var.block_public_http && var.manage_security_rulesets)
    error_message = "block_public_http and manage_security_rulesets cannot both be true: Cloudflare allows only one http_request_firewall_custom entrypoint ruleset per zone. Use block_public_http alone for email-only lockdown, or manage_security_rulesets without block_public_http for selective WAF rules."
  }
}

resource "cloudflare_ruleset" "block_public_http" {
  count = var.block_public_http ? 1 : 0

  zone_id = local.zone_id
  name    = "default"
  kind    = "zone"
  phase   = "http_request_firewall_custom"

  rules = [
    {
      action      = "block"
      enabled     = true
      description = "Deny all public web traffic"
      expression  = "true"
    },
    {
      action      = "block"
      enabled     = true
      description = "mTLS-enforced authentication [Template]"
      expression  = "(not cf.tls_client_auth.cert_verified and http.request.uri.path in {\"\"})"
    },
    {
      action      = "block"
      enabled     = true
      description = "User agent blocking [Template]"
      expression  = "(http.user_agent eq \"BadBot/1.0.2 (+http://bad.bot)\")"
    },
  ]
}

resource "cloudflare_ruleset" "waf_custom" {
  count = var.manage_security_rulesets && !var.block_public_http ? 1 : 0

  zone_id = local.zone_id
  name    = "Private zone WAF (${var.environment})"
  kind    = "zone"
  phase   = "http_request_firewall_custom"

  rules = [
    {
      action      = "block"
      enabled     = true
      description = "Block unverified bots"
      expression  = "(cf.client.bot) and not (cf.verified_bot)"
    },
    {
      action      = "block"
      enabled     = true
      description = "Block obvious SQLi in query string"
      expression  = "(http.request.uri.query contains \"union select\") or (http.request.uri.query contains \"'; drop\")"
    },
  ]
}

resource "cloudflare_ruleset" "rate_limit" {
  count = var.manage_security_rulesets && length(var.worker_subdomains) > 0 ? 1 : 0

  zone_id = local.zone_id
  name    = "Worker subdomain rate limit"
  kind    = "zone"
  phase   = "http_ratelimit"

  rules = [
    for sub in var.worker_subdomains : {
      action      = "block"
      enabled     = true
      description = "Rate limit ${sub}.${var.zone_name}"
      expression  = "(http.host eq \"${sub}.${var.zone_name}\")"
      ratelimit = {
        characteristics     = ["ip.src", "cf.colo.id"]
        period              = 60
        requests_per_period = 120
        mitigation_timeout  = 600
      }
    }
  ]
}

resource "cloudflare_ruleset" "security_headers" {
  count = var.manage_security_rulesets ? 1 : 0

  zone_id = local.zone_id
  name    = "Security headers (${var.environment})"
  kind    = "zone"
  phase   = "http_response_headers_transform"

  rules = [{
    action      = "rewrite"
    enabled     = true
    description = "Baseline security headers"
    expression  = "true"
    action_parameters = {
      headers = {
        "Strict-Transport-Security" = {
          operation = "set"
          value     = "max-age=31536000; includeSubDomains; preload"
        }
        "X-Content-Type-Options" = {
          operation = "set"
          value     = "nosniff"
        }
        "X-Frame-Options" = {
          operation = "set"
          value     = "DENY"
        }
        "Referrer-Policy" = {
          operation = "set"
          value     = "strict-origin-when-cross-origin"
        }
        "Permissions-Policy" = {
          operation = "set"
          value     = "camera=(), microphone=(), geolocation=(), payment=()"
        }
        "Cross-Origin-Opener-Policy" = {
          operation = "set"
          value     = "same-origin"
        }
        "Cross-Origin-Resource-Policy" = {
          operation = "set"
          value     = "same-site"
        }
        "Content-Security-Policy" = {
          operation = "set"
          value     = "default-src 'self'; frame-ancestors 'none'; base-uri 'self'; form-action 'self'"
        }
      }
    }
  }]
}
