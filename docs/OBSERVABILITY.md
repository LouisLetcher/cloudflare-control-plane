# Observability

## Workers

- Enable `observability.enabled` in each app's `wrangler.jsonc` (see `examples/cron-worker/wrangler.jsonc.example`).
- Tail logs: `npx wrangler tail` in the app directory.

## Terraform Logpush (optional)

Set in `terraform.tfvars`:

```hcl
enable_logpush  = true
logpush_bucket  = "your-logs-bucket"
```

Creates HTTP request Logpush to R2 for the zone.

## CLI tools (OpenTelemetry)

Python tools emit OTel spans to stderr console exporter:

```bash
python3 -m tools.preflight
python3 -m tools.sync_wrangler --dry-run
```

Structured JSON logs include `trace_id` for correlation.

## Metrics to watch

- Email Routing status (`terraform output email_routing_status`)
- Worker `/health` or `/status` endpoints (app-specific)
- Cloudflare Analytics → Security events (WAF blocks)
