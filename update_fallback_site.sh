#!/bin/bash

# ===================================================================================
# Deploy or update the Akami Converter REALITY fallback site (/var/www/site)
# and enforce strict SNI (reject TLS handshakes without SNI).
# Works for existing Angie, Caddy, and Nginx Remnawave installs.
#
# Usage:
#   sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/kugona/remnawave-installer/main/update_fallback_site.sh)"
#
# Optional flags:
#   --site-dir=/var/www/site       Target directory for static site files
#   --branch=main                  GitHub branch to fetch site/ from
#   --files-only                   Only download site files; do not touch web server configs
# ===================================================================================

set -euo pipefail

SITE_DIR="/var/www/site"
BRANCH="main"
FILES_ONLY="false"
REPO_RAW="https://raw.githubusercontent.com/kugona/remnawave-installer/refs/heads"
SITE_FILES=("index.html" "styles.css" "app.js" "encoders.js" "favicon.svg" "robots.txt" "site.webmanifest")

if [[ "${1:-}" == "@" ]]; then
    shift
fi

for arg in "$@"; do
    case "$arg" in
        --site-dir=*)
            SITE_DIR="${arg#*=}"
            ;;
        --branch=*)
            BRANCH="${arg#*=}"
            ;;
        --files-only)
            FILES_ONLY="true"
            ;;
        -h|--help)
            echo "Usage: sudo bash update_fallback_site.sh [--site-dir=/var/www/site] [--branch=main] [--files-only]"
            exit 0
            ;;
        *)
            echo "[WARN] Unknown argument ignored: $arg" >&2
            ;;
    esac
done

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;36m'
NC='\033[0m'

info() { echo -e "${BLUE}[INFO]${NC} $*"; }
ok()   { echo -e "${GREEN}[OK]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
err()  { echo -e "${RED}[ERROR]${NC} $*" >&2; }

if [ "$(id -u)" -ne 0 ]; then
    err "Root privileges required. Run with sudo."
    exit 1
fi

download_site() {
    local tmp_dir
    tmp_dir=$(mktemp -d /tmp/akami-site-XXXXXX)
    local base_url="$REPO_RAW/$BRANCH/site"

    info "Downloading Akami Converter fallback site from branch '$BRANCH'..."
    for f in "${SITE_FILES[@]}"; do
        if ! curl -fsSL --retry 2 --connect-timeout 10 --max-time 30 "$base_url/$f" -o "$tmp_dir/$f"; then
            rm -rf "$tmp_dir"
            err "Failed to download $base_url/$f"
            exit 1
        fi
    done

    mkdir -p "$SITE_DIR"
    chmod 755 "$SITE_DIR"

    if [ -f "$SITE_DIR/index.html" ]; then
        local backup_dir="${SITE_DIR}.backup-$(date +%Y%m%d-%H%M%S)"
        cp -a "$SITE_DIR" "$backup_dir"
        info "Previous site backed up to $backup_dir"
    fi

    for f in "${SITE_FILES[@]}"; do
        mv -f "$tmp_dir/$f" "$SITE_DIR/$f"
        chmod 644 "$SITE_DIR/$f"
    done
    rm -rf "$tmp_dir"
    ok "Akami Converter fallback site installed to $SITE_DIR"
}

patch_angie_dir() {
    local dir="$1"
    [ -f "$dir/angie.conf" ] && [ -f "$dir/docker-compose.yml" ] || return 1

    info "Configuring Angie in $dir (Akami Converter + ssl_reject_handshake on)..."

    # Ensure mime.types is loaded
    if ! grep -q 'mime\.types' "$dir/angie.conf"; then
        sed -i '/default_type application\/octet-stream;/i\    include /etc/angie/mime.types;' "$dir/angie.conf"
    fi

    # Extract existing spiderX path from snippets/deny.conf if present
    local spider_x=""
    if [ -f "$dir/snippets/deny.conf" ]; then
        spider_x=$(awk '/^[[:space:]]*location[[:space:]]*=[[:space:]]*\// { print $3; exit }' "$dir/snippets/deny.conf" | tr -d '{')
    fi

    mkdir -p "$dir/snippets"
    if [ -n "$spider_x" ]; then
        cat >"$dir/snippets/selfsteal.conf" <<EOF
root /var/www/site;
index index.html;

location = $spider_x {
    return 401;
}

location / {
    try_files \$uri \$uri/ =404;
}
EOF
    else
        cat >"$dir/snippets/selfsteal.conf" <<'EOF'
root /var/www/site;
index index.html;

location / {
    try_files $uri $uri/ =404;
}
EOF
    fi

    # Switch selfsteal server block to selfsteal.conf and enforce ssl_reject_handshake on
    if [ -f "$dir/conf.d/sites.conf" ]; then
        python3 - "$dir/conf.d/sites.conf" <<'PYEOF'
import sys, re
path = sys.argv[1]
txt = open(path, 'r', encoding='utf-8').read()
blocks = re.split(r'(?=\nserver\s*\{)', txt)

tls_listen = None
has_reject = False
for blk in blocks:
    if 'ssl_reject_handshake on;' in blk:
        has_reject = True

for i, blk in enumerate(blocks):
    m_tls = re.search(r'^\s*listen\s+(127\.0\.0\.1:\d+\s+ssl|443\s+ssl)', blk, re.M)
    if m_tls and 'acme selfsteal;' in blk:
        tls_listen = m_tls.group(1)
        blk = re.sub(r'(listen\s+[^\n;]*\bssl)\s+default_server;', r'\1;', blk)
        blk = blk.replace('include /etc/angie/snippets/deny.conf;', 'include /etc/angie/snippets/selfsteal.conf;')
        blocks[i] = blk

if not has_reject and tls_listen:
    reject_block = f"\nserver {{\n    listen {tls_listen} default_server;\n    server_name _;\n    ssl_reject_handshake on;\n}}\n"
    for i, blk in enumerate(blocks):
        if 'acme selfsteal;' in blk:
            blocks.insert(i, reject_block)
            break

open(path, 'w', encoding='utf-8').write(''.join(blocks))
PYEOF
    fi

    # Add /var/www/site mount to docker-compose.yml if missing
    if ! grep -q ':/var/www/site' "$dir/docker-compose.yml"; then
        sed -i "/\.\/snippets:\/etc\/angie\/snippets:ro/a\            - $SITE_DIR:/var/www/site:ro" "$dir/docker-compose.yml"
    fi

    (cd "$dir" && docker compose up -d --force-recreate)
    ok "Angie in $dir updated and restarted (no-SNI handshakes rejected)"
    return 0
}

patch_caddy_dir() {
    local dir="$1"
    [ -f "$dir/Caddyfile" ] && [ -f "$dir/docker-compose.yml" ] || return 1

    info "Configuring Caddy in $dir (Akami Converter + strict SNI without default_sni)..."

    python3 - "$dir/Caddyfile" <<'PYEOF'
import sys, re
path = sys.argv[1]
txt = open(path, 'r', encoding='utf-8').read()

# Remove default_sni so Caddy rejects TLS ClientHello without SNI
txt = re.sub(r'^[ \t]*default_sni[ \t]+[^\n]*\n', '', txt, flags=re.M)

# Ensure strict_sni_host on inside global servers { ... } block
if 'strict_sni_host' not in txt:
    txt = re.sub(
        r'(servers\s*\{\s*\n(?:[^\n]*\n)*?)([ \t]*\})',
        r'\1        strict_sni_host on\n\2',
        txt,
        count=1
    )

spider_match = re.search(r'\(deny\)\s*\{[^}]*handle\s+(/\S+)\s*\{\s*respond\s+401', txt, re.S)
spider_x = spider_match.group(1) if spider_match else ''

if '(selfsteal)' not in txt:
    if spider_x:
        snippet = f"""
(selfsteal) {{
    encode zstd gzip

    handle {spider_x} {{
        respond 401
    }}
    handle {{
        root * /var/www/site
        file_server
    }}
}}
"""
    else:
        snippet = """
(selfsteal) {
    encode zstd gzip
    root * /var/www/site
    file_server
}
"""
    txt = re.sub(r'(\(deny\)\s*\{.*?\n\})', r'\1\n' + snippet.strip(), txt, count=1, flags=re.S)

def repl_block(m):
    header = m.group(1)
    body = m.group(2)
    if header.strip().startswith(':80') or ':9444' in header:
        return m.group(0)
    if 'import deny' in body and 'bind 127.0.0.1' in body:
        body = body.replace('import deny', 'import selfsteal')
    return header + body

txt = re.sub(r'((?:https?://[^\s{]+|:80)\s*\{)([^}]*\})', repl_block, txt, flags=re.S)
open(path, 'w', encoding='utf-8').write(txt)
PYEOF

    if ! grep -q ':/var/www/site' "$dir/docker-compose.yml"; then
        sed -i "/\.\/conf\.d:\/etc\/caddy\/conf\.d:ro/a\            - $SITE_DIR:/var/www/site:ro" "$dir/docker-compose.yml"
    fi

    (cd "$dir" && docker compose up -d --force-recreate)
    ok "Caddy in $dir updated and restarted (no-SNI handshakes rejected)"
    return 0
}

download_site

if [ "$FILES_ONLY" = "true" ]; then
    exit 0
fi

UPDATED=false
for dir in "/opt/remnanode/selfsteal" "/opt/remnawave/angie" "/opt/remnawave/caddy"; do
    if [ -f "$dir/nginx.conf" ]; then
        ok "Nginx in $dir already serves $SITE_DIR with ssl_reject_handshake on (no restart needed)"
        UPDATED=true
    elif [ -f "$dir/angie.conf" ]; then
        patch_angie_dir "$dir" && UPDATED=true
    elif [ -f "$dir/Caddyfile" ]; then
        patch_caddy_dir "$dir" && UPDATED=true
    fi
done

if [ "$UPDATED" = "false" ]; then
    warn "No existing Angie, Caddy, or Nginx selfsteal directory found; site files are ready in $SITE_DIR."
fi
