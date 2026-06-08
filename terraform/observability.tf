resource "cloudflare_logpush_job" "http_requests" {
  count = var.enable_logpush && var.logpush_bucket != "" ? 1 : 0

  zone_id          = local.zone_id
  name             = "http-requests-${var.environment}"
  enabled          = true
  destination_conf = "r2://${var.logpush_bucket}/logs/http?account-id=${var.account_id}"
  dataset          = "http_requests"

  output_options = {
    field_names = ["ClientIP", "ClientRequestHost", "ClientRequestMethod", "ClientRequestURI", "EdgeResponseStatus", "RayID"]
  }
}
