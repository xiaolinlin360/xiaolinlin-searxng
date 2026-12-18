#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Compose tracks image and environment changes. Include the bind-mounted config too.
config_hash=$(git rev-parse HEAD:config)
compose=(sudo -n SEARXNG_CONFIG_HASH="$config_hash" docker compose -p xiaolinlin-searxng)
"${compose[@]}" config --quiet
"${compose[@]}" up -d
curl -fsS --retry 15 --retry-all-errors --retry-delay 2 --max-time 5 \
  http://127.0.0.1:4000/healthz | grep -qx OK

site=zz-xsearxng.conf
available="/etc/nginx/sites-available/$site"
enabled="/etc/nginx/sites-enabled/$site"
if ! cmp -s deploy/nginx.conf "$available" || [[ ! -L "$enabled" ]]; then
  backup=$(mktemp)
  trap 'rm -f "$backup"' EXIT
  if [[ -f "$available" ]]; then cp "$available" "$backup"; fi
  sudo -n install -m 644 deploy/nginx.conf "$available"
  if [[ ! -L "$enabled" ]]; then sudo -n ln -s "$available" "$enabled"; fi
  if ! sudo -n nginx -t || ! sudo -n systemctl reload nginx; then
    if [[ -s "$backup" ]]; then
      sudo -n install -m 644 "$backup" "$available"
    else
      sudo -n unlink "$enabled"
      sudo -n unlink "$available"
    fi
    exit 1
  fi
fi
# The origin certificate is issued by Cloudflare. The workflow also verifies public TLS.
curl -kfsS --retry 4 --retry-all-errors --retry-delay 1 --max-time 5 \
  --resolve xsearxng.xiaolinlin.xyz:443:127.0.0.1 \
  https://xsearxng.xiaolinlin.xyz/healthz | grep -qx OK
echo "SearXNG deployed: $(git rev-parse --short HEAD)"
