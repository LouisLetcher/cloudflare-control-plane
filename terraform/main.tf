data "cloudflare_zone" "main" {
  filter = {
    name = var.zone_name
  }
}

data "cloudflare_zone" "staging" {
  count = var.staging_zone_name != "" ? 1 : 0
  filter = {
    name = var.staging_zone_name
  }
}
