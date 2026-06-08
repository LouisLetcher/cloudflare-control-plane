variable "cloudflare_api_token" {
  type        = string
  sensitive   = true
  description = "Scoped Cloudflare API token."
}

variable "account_id" {
  type        = string
  description = "Cloudflare account ID."
}

variable "zone_name" {
  type        = string
  description = "Primary zone (e.g. example.com)."
}

variable "environment" {
  type        = string
  description = "Environment label (production, staging)."
  default     = "production"
}

variable "email_destination" {
  type        = string
  description = "Verified destination inbox for forwarded mail."
}

variable "custom_email_addresses" {
  type = list(object({
    local_part      = string
    name            = optional(string)
    priority        = optional(number, 0)
    route_to_worker = optional(bool, false)
  }))
  description = "Custom @zone_name addresses. Set route_to_worker=true to send to email-router Worker."
  default     = []
}

variable "enable_catch_all" {
  type    = bool
  default = false
}

variable "enable_dmarc_reports" {
  type        = bool
  description = "Create dmarc@ and forward to email_destination."
  default     = true
}

variable "enable_tls_reports" {
  type        = bool
  description = "Create tls-report@ for SMTP TLS reporting."
  default     = false
}

variable "worker_subdomains" {
  type    = list(string)
  default = []
}

variable "enable_access" {
  type        = bool
  description = "Protect worker admin paths with Cloudflare Access."
  default     = true
}

variable "admin_emails" {
  type        = list(string)
  description = "Emails allowed through Cloudflare Access."
  default     = []
}

variable "access_admin_paths" {
  type        = list(string)
  description = "Path prefixes protected by Access on worker subdomains."
  default     = ["/poll", "/admin"]
}

variable "shared_kv_namespaces" {
  type    = list(string)
  default = ["APP_STATE", "EMAIL_ROUTER_STATE"]
}

variable "import_kv_namespace_ids" {
  type        = map(string)
  description = "Adopt existing KV namespaces (e.g. APP_STATE created by wrangler). Title => id."
  default     = {}
}

variable "email_router_worker_name" {
  type        = string
  description = "Name of the deployed email-router Worker (wrangler deploy)."
  default     = "email-router"
}

variable "enable_email_router_worker" {
  type        = bool
  description = "Route route_to_worker=true addresses to email_router_worker_name."
  default     = false
}

variable "enable_logpush" {
  type    = bool
  default = false
}

variable "logpush_bucket" {
  type        = string
  description = "R2 bucket name for HTTP request logs (when enable_logpush=true)."
  default     = ""
}

variable "apex_proxied" {
  type    = bool
  default = true
}

variable "enable_www_redirect" {
  type    = bool
  default = true
}

variable "manage_apex_dns" {
  type        = bool
  description = "Manage apex AAAA placeholder. Keep false for email-only zones with no public web."
  default     = false
}

variable "manage_www_dns" {
  type        = bool
  description = "Manage www CNAME. Set false when www is configured elsewhere."
  default     = false
}

variable "manage_mta_sts_dns" {
  type        = bool
  description = "Manage mta-sts DNS records."
  default     = false
}

variable "manage_dmarc_dns" {
  type        = bool
  description = "Manage _dmarc TXT. Set false to preserve an existing DMARC policy."
  default     = false
}

variable "manage_zone_settings" {
  type        = bool
  description = "Apply zone setting overrides (SSL, HTTPS, TLS, etc.)."
  default     = true
}

variable "manage_email_routing" {
  type        = bool
  description = "Manage Email Routing settings and forward rules."
  default     = true
}

variable "manage_email_destination_address" {
  type        = bool
  description = "Register email_destination in Email Routing. Set false if already verified."
  default     = false
}

variable "manage_security_rulesets" {
  type        = bool
  description = "Create custom WAF, rate limit, and security header rulesets. Mutually exclusive with block_public_http (one http_request_firewall_custom entrypoint per zone)."
  default     = false
}

variable "block_public_http" {
  type        = bool
  description = "Block all HTTP/HTTPS at the zone edge. Email (MX) is unaffected. Use for email-only zones."
  default     = false
}

variable "staging_zone_name" {
  type        = string
  description = "Optional staging zone for multi-env (Phase 4)."
  default     = ""
}
