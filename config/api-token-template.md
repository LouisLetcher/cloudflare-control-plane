# Cloudflare API token checklist

Create token: **My Profile → API Tokens → Create Token → Create Custom Token**

## Name

`cloudflare-control-plane-terraform`

## Permissions

### Zone permissions (include → Specific zone → your domain)

- Email Routing → **Edit**
- DNS → **Edit**
- Zone Settings → **Edit**
- Zone → **Read**
- Firewall Services → **Edit** (legacy firewall API fallback)
- Transform Rules → **Edit** (response headers)

### Account permissions (include → your account)

- **Account WAF → Edit** (required for `block_public_http` Terraform ruleset)
- Workers KV Storage → **Edit**
- Account Settings → **Read**

Optional if worker deploy runs from this machine with the same token:

- Workers Scripts → **Edit**
- Workers Tail → **Read**

## Client IP / TTL

- Leave TTL default unless you have a fixed egress IP for CI.
- For GitHub Actions plan-only, create a second read-only token later.

## Storage

```bash
cp .env.cloudflare.example .env.cloudflare
# paste token — file is gitignored
```

Verify:

```bash
export CLOUDFLARE_API_TOKEN="$(grep CLOUDFLARE_API_TOKEN .env.cloudflare | cut -d= -f2-)"
curl -s -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  "https://api.cloudflare.com/client/v4/user/tokens/verify" | python3 -m json.tool
```
