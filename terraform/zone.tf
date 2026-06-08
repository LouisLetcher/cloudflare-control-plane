locals {
  zone_settings = {
    ssl                      = "strict"
    always_use_https         = "on"
    min_tls_version          = "1.2"
    tls_1_3                  = "on"
    automatic_https_rewrites = "on"
    opportunistic_encryption = "on"
    security_level           = "high"
    browser_check            = "on"
    email_obfuscation        = "on"
    hotlink_protection       = "on"
    privacy_pass             = "on"
    http3                    = "on"
    websockets               = "on"
    brotli                   = "on"
  }
}

resource "cloudflare_zone_setting" "main" {
  for_each = var.manage_zone_settings ? local.zone_settings : {}

  zone_id    = local.zone_id
  setting_id = each.key
  value      = each.value
}
