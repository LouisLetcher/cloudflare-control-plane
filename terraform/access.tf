resource "cloudflare_zero_trust_access_identity_provider" "email_otp" {
  count = local.access_enabled ? 1 : 0

  account_id = var.account_id
  name       = "Email OTP (${var.environment})"
  type       = "onetimepin"
  config     = {}
}

resource "cloudflare_zero_trust_access_application" "worker_admin" {
  for_each = local.access_enabled ? toset(var.worker_subdomains) : toset([])

  zone_id                   = local.zone_id
  name                      = "Worker admin — ${each.value}.${var.zone_name}"
  domain                    = "${each.value}.${var.zone_name}"
  type                      = "self_hosted"
  session_duration          = "24h"
  auto_redirect_to_identity = true
  allowed_idps              = [cloudflare_zero_trust_access_identity_provider.email_otp[0].id]

  policies = concat(
    [{
      name       = "Allow admin emails"
      decision   = "allow"
      precedence = 1
      include = [for email in var.admin_emails : {
        email = { email = email }
      }]
    }],
    [{
      name       = "Deny everyone else"
      decision   = "deny"
      precedence = 2
      include = [{
        everyone = {}
      }]
    }],
  )
}
