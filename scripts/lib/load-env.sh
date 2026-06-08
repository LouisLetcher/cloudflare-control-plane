# shellcheck shell=bash
# Shared env loading for plan/apply scripts. Source after ROOT is set.
load_env_file() {
  local file="$1"
  shift
  [[ -f "$file" ]] || return 0
  eval "$(python3 - "$file" "$@" <<'PY'
import pathlib, shlex, sys
path = pathlib.Path(sys.argv[1])
allowed = set(sys.argv[2:]) if len(sys.argv) > 2 else None
for line in path.read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#") or "=" not in line:
        continue
    key, value = line.split("=", 1)
    key = key.strip()
    if allowed is not None and key not in allowed:
        continue
    value = value.strip().strip('"').strip("'")
    if key:
        print(f"export {key}={shlex.quote(value)}")
PY
)"
}

load_cloudflare_env() {
  load_env_file "${ROOT}/.env.cloudflare" CLOUDFLARE_API_TOKEN
  load_env_file "${ROOT}/.env" CLOUDFLARE_ACCOUNT_ID CLOUDFLARE_ZONE_NAME EMAIL_DESTINATION
  export CF_CONTROL_PLANE_ROOT="$ROOT"
  export PYTHONPATH="$ROOT${PYTHONPATH:+:$PYTHONPATH}"
  if [[ -n "${CLOUDFLARE_API_TOKEN:-}" && "${CLOUDFLARE_API_TOKEN}" != your-* ]]; then
    export TF_VAR_cloudflare_api_token="$CLOUDFLARE_API_TOKEN"
  fi
}
