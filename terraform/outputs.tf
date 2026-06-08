output "zone_id" {
  value       = local.zone_id
  description = "Cloudflare zone ID."
}

output "zone_name" {
  value = var.zone_name
}

output "environment" {
  value = var.environment
}

output "email_routing_status" {
  value = var.manage_email_routing ? cloudflare_email_routing_settings.main[0].status : null
}

output "custom_email_addresses" {
  value = [for addr in var.custom_email_addresses : "${addr.local_part}@${var.zone_name}"]
}

output "shared_kv_namespace_ids" {
  value       = local.kv_namespace_ids
  description = "KV namespace IDs — sync to app wrangler.jsonc via scripts/sync-kv-wrangler.sh"
}

output "worker_subdomains" {
  value = var.worker_subdomains
}

output "access_enabled" {
  value = local.access_enabled
}

output "staging_zone_id" {
  value = try(data.cloudflare_zone.staging[0].id, null)
}
