# Email routing

Cloudflare Email Routing gives you `@yourdomain.com` addresses without running a mail server.

## Flow

1. Terraform enables routing: `cloudflare_email_routing_settings`
2. Destination inbox is verified: `cloudflare_email_routing_address`
3. Custom addresses forward mail: `cloudflare_email_routing_rule`

MX/SPF records are managed by Cloudflare when routing is enabled.

## Configure addresses

In `terraform/terraform.tfvars`:

```hcl
email_destination = "you@gmail.com"

custom_email_addresses = [
  { local_part = "hello", name = "Website contact" },
  { local_part = "alerts", name = "Worker notifications" },
]
```

Apply, then confirm the destination verification email from Cloudflare.

## Catch-all

```hcl
enable_catch_all = true
```

Forwards all unmatched `@yourdomain` mail. Convenient but increases spam. Default is `false`.

On an adopted zone, catch-all may already be set to **DROP** in the dashboard — leave `enable_catch_all = false` unless you explicitly want Terraform to manage it.

## DMARC

If `manage_dmarc_dns = true`, this stack creates a monitoring record:

```
v=DMARC1; p=none; rua=mailto:dmarc@yourdomain.com; ...
```

When adopting a live zone with an existing `_dmarc` (e.g. `p=reject`), keep `manage_dmarc_dns = false` so Terraform does not overwrite it.

## Sending mail *from* your domain

Email Routing is **inbound only**. To send as `@yourdomain.com`, use your mail provider's SMTP (Google Workspace, Fastmail, etc.) and add their DKIM/SPF records separately.

## Troubleshooting

```bash
bash scripts/verify-zone.sh
```

Dashboard: **Email → Email Routing** — status should be `ready`. If `misconfigured`, check MX conflicts with a previous provider.
