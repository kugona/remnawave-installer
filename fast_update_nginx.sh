#!/bin/bash

# ===================================================================================
# Fast zero-downtime Nginx config updater for Remnawave XHTTP Direct (Option #4)
#
# Usage:
#   sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/kugona/remnawave-installer/main/fast_update_nginx.sh)"
#
# Optional flags:
#   --dir=/opt/remnanode/selfsteal   Path to Nginx selfsteal directory
#   --container=nginx-selfsteal      Docker container name
#   --sysctl                         Also update /etc/sysctl.d/99-xhttp-sysctl.conf
# ===================================================================================

set -euo pipefail

SELFSTEAL_DIR="/opt/remnanode/selfsteal"
CONTAINER_NAME="nginx-selfsteal"
APPLY_SYSCTL="false"

if [[ "${1:-}" == "@" ]]; then
    shift
fi

for arg in "$@"; do
    case "$arg" in
        --dir=*)
            SELFSTEAL_DIR="${arg#*=}"
            ;;
        --container=*)
            CONTAINER_NAME="${arg#*=}"
            ;;
        --sysctl|--with-sysctl)
            APPLY_SYSCTL="true"
            ;;
        -h|--help)
            echo "Usage: sudo bash fast_update_nginx.sh [--dir=/opt/remnanode/selfsteal] [--container=nginx-selfsteal] [--sysctl]"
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

info()  { echo -e "${BLUE}[INFO]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
err()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }

if [ "$(id -u)" -ne 0 ]; then
    err "Root privileges required. Run with sudo."
    exit 1
fi

NGINX_CONF="$SELFSTEAL_DIR/nginx.conf"
SITE_CONF="$SELFSTEAL_DIR/conf.d/xhttp.conf"

if [ ! -f "$NGINX_CONF" ] || [ ! -f "$SITE_CONF" ]; then
    err "Nginx XHTTP configs not found in $SELFSTEAL_DIR (expected nginx.conf and conf.d/xhttp.conf)."
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    err "Docker is not installed or not in PATH."
    exit 1
fi

if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
    err "Container '$CONTAINER_NAME' is not running. Start it first or pass --container=NAME."
    exit 1
fi

# -----------------------------------------------------------------------------------
# Auto-detect existing parameters from current xhttp.conf
# -----------------------------------------------------------------------------------
DOMAIN=$(awk '
    /^[[:space:]]*server_name[[:space:]]+/ {
        for (i = 2; i <= NF; i++) {
            v = $i
            sub(/;$/, "", v)
            if (v != "_" && v != "") {
                print v
                exit
            }
        }
    }
' "$SITE_CONF")

if [ -z "$DOMAIN" ]; then
    DOMAIN=$(awk '
        /^[[:space:]]*ssl_certificate[[:space:]]+/ {
            if (match($2, /\/live\/[^\/]+\//)) {
                s = substr($2, RSTART + 6, RLENGTH - 7)
                print s
                exit
            }
        }
    ' "$SITE_CONF")
fi

XHTTP_PATH=$(awk '
    /^[[:space:]]*location[[:space:]]*=[[:space:]]*\// {
        for (i = 1; i <= NF; i++) {
            if ($i ~ /^\//) {
                p = $i
                sub(/\{$/, "", p)
                print p
                exit
            }
        }
    }
' "$SITE_CONF")

UPSTREAM_SERVER=$(awk '
    /^[[:space:]]*upstream[[:space:]]+xray_xhttp/ { in_u = 1; next }
    in_u && /^[[:space:]]*\}/ { in_u = 0 }
    in_u && /^[[:space:]]*server[[:space:]]+/ {
        s = $2
        sub(/;$/, "", s)
        print s
        exit
    }
' "$SITE_CONF")
UPSTREAM_SERVER="${UPSTREAM_SERVER:-unix:/dev/shm/xray-xhttp.sock}"

SSL_CERT=$(awk '/^[[:space:]]*ssl_certificate[[:space:]]+/ { v=$2; sub(/;$/, "", v); print v; exit }' "$SITE_CONF")
SSL_KEY=$(awk '/^[[:space:]]*ssl_certificate_key[[:space:]]+/ { v=$2; sub(/;$/, "", v); print v; exit }' "$SITE_CONF")
SSL_CERT="${SSL_CERT:-/etc/letsencrypt/live/$DOMAIN/fullchain.pem}"
SSL_KEY="${SSL_KEY:-/etc/letsencrypt/live/$DOMAIN/privkey.pem}"

SITE_ROOT=$(awk '
    /^[[:space:]]*location[[:space:]]+\^~[[:space:]]+\/\.well-known/ { in_acme = 1 }
    in_acme && /^[[:space:]]*\}/ { in_acme = 0; next }
    !in_acme && /^[[:space:]]*root[[:space:]]+/ {
        v = $2
        sub(/;$/, "", v)
        print v
        exit
    }
' "$SITE_CONF")
SITE_ROOT="${SITE_ROOT:-/var/www/site}"

CERTBOT_ROOT=$(awk '
    /^[[:space:]]*location[[:space:]]+\^~[[:space:]]+\/\.well-known/ { in_acme = 1; next }
    in_acme && /^[[:space:]]*\}/ { in_acme = 0 }
    in_acme && /^[[:space:]]*root[[:space:]]+/ {
        v = $2
        sub(/;$/, "", v)
        print v
        exit
    }
' "$SITE_CONF")
CERTBOT_ROOT="${CERTBOT_ROOT:-/var/www/certbot}"

EXISTING_CURVE=$(awk '/^[[:space:]]*ssl_ecdh_curve[[:space:]]+/ { v=$2; sub(/;$/, "", v); print v; exit }' "$SITE_CONF")
if [ -n "$EXISTING_CURVE" ]; then
    SSL_ECDH_CURVE="$EXISTING_CURVE"
else
    SSL_ECDH_CURVE="X25519MLKEM768:X25519:prime256v1:secp384r1"
fi

if [ -z "$DOMAIN" ] || [ -z "$XHTTP_PATH" ]; then
    err "Failed to auto-detect domain ('$DOMAIN') or XHTTP path ('$XHTTP_PATH') from $SITE_CONF."
    err "No files were modified."
    exit 1
fi

info "Detected configuration:"
echo "  Container: $CONTAINER_NAME"
echo "  Directory: $SELFSTEAL_DIR"
echo "  Domain:    $DOMAIN"
echo "  Path:      $XHTTP_PATH"
echo "  Upstream:  $UPSTREAM_SERVER"
echo "  Curve:     $SSL_ECDH_CURVE"
echo

# -----------------------------------------------------------------------------------
# Backup existing configs before making any changes
# -----------------------------------------------------------------------------------
BACKUP_DIR="$SELFSTEAL_DIR/.backup-nginx-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"
cp -a "$NGINX_CONF" "$BACKUP_DIR/nginx.conf"
cp -a "$SITE_CONF" "$BACKUP_DIR/xhttp.conf"
info "Backup saved to $BACKUP_DIR"

rollback() {
    warn "Restoring previous Nginx configs from $BACKUP_DIR..."
    cp -f "$BACKUP_DIR/nginx.conf" "$NGINX_CONF"
    cp -f "$BACKUP_DIR/xhttp.conf" "$SITE_CONF"
    docker exec "$CONTAINER_NAME" nginx -t >/dev/null 2>&1 || true
    err "Update aborted; previous working configuration has been restored."
}

nginx_has_ipv6() {
    grep -q . /proc/net/if_inet6 2>/dev/null
}

nginx_http_listens() {
    local params="$1"
    echo "    listen 80$params;"
    if nginx_has_ipv6; then
        echo "    listen [::]:80$params;"
    fi
}

nginx_tls_listens() {
    local params="$1"
    echo "    listen 443 ssl$params;"
    if nginx_has_ipv6; then
        echo "    listen [::]:443 ssl$params;"
    fi
}

write_base_config() {
    cat >"$NGINX_CONF" <<'EOF'
user nginx;
worker_processes auto;
worker_cpu_affinity auto;
worker_rlimit_nofile 32768;
pid /run/nginx.pid;
error_log /var/log/nginx/error.log warn;

events {
    worker_connections 4096;
    multi_accept on;
    use epoll;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;

    server_tokens off;
    access_log off;

    sendfile on;
    tcp_nopush on;
    tcp_nodelay on;
    reset_timedout_connection off;

    keepalive_timeout 180s;
    keepalive_time 30m;
    keepalive_requests 10000;
    client_header_timeout 15s;
    client_body_timeout 30s;
    send_timeout 30s;
    client_header_buffer_size 1k;
    large_client_header_buffers 2 8k;

    http2_recv_buffer_size 512k;

    open_file_cache max=256 inactive=60s;
    open_file_cache_valid 30s;
    open_file_cache_min_uses 2;
    open_file_cache_errors on;

    types_hash_max_size 2048;
    server_names_hash_bucket_size 64;

    gzip on;
    gzip_static on;
    gzip_comp_level 2;
    gzip_min_length 1024;
    gzip_types text/plain text/css application/javascript application/json application/manifest+json image/svg+xml;

    include /etc/nginx/conf.d/*.conf;
}
EOF
}

write_site_config() {
    local curve="$1"

    cat >"$SITE_CONF" <<EOF
upstream xray_xhttp {
    server $UPSTREAM_SERVER;
    keepalive 32;
    keepalive_requests 10000;
    keepalive_timeout 180s;
    keepalive_time 30m;
}

server {
$(nginx_http_listens " default_server")
    server_name _;
    return 444;
}

server {
$(nginx_http_listens "")
    server_name $DOMAIN;

    location ^~ /.well-known/acme-challenge/ {
        root $CERTBOT_ROOT;
        default_type "text/plain";
    }

    location / {
        return 301 https://\$host\$request_uri;
    }
}

server {
$(nginx_tls_listens " default_server")
    server_name _;

    ssl_reject_handshake on;
}

server {
$(nginx_tls_listens "")
    http2 on;
    server_name $DOMAIN;

    ssl_certificate     $SSL_CERT;
    ssl_certificate_key $SSL_KEY;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305;
    ssl_ecdh_curve $curve;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:XHTTP_SSL:4m;
    ssl_session_timeout 30m;
    ssl_session_tickets off;
    ssl_buffer_size 8k;

    http2_max_concurrent_streams 128;
    http2_body_preread_size 1m;
    http2_chunk_size 8k;

    root $SITE_ROOT;
    index index.html;

    location ~* \.(css|js|svg|webmanifest)$ {
        expires 7d;
        add_header Cache-Control "public, max-age=604800";
        try_files \$uri =404;
    }

    location / {
        try_files \$uri \$uri/ =404;
    }

    location @stub_404 {
        return 404;
    }

    location = $XHTTP_PATH {
        access_log off;

        if (\$request_method != POST) {
            return 404;
        }

        client_max_body_size 0;
        client_body_timeout 3600s;
        client_body_buffer_size 1m;
        send_timeout 120s;

        grpc_pass grpc://xray_xhttp;
        grpc_set_header Host \$host;
        grpc_set_header X-Real-IP \$remote_addr;
        grpc_set_header X-Forwarded-For \$remote_addr;
        grpc_socket_keepalive on;

        grpc_buffer_size 64k;
        grpc_connect_timeout 5s;
        grpc_read_timeout 3600s;
        grpc_send_timeout 3600s;
        grpc_next_upstream error timeout invalid_header;
        grpc_next_upstream_tries 2;

        grpc_intercept_errors on;
        error_page 400 403 404 405 500 502 503 504 =404 @stub_404;
    }
}
EOF
}

write_base_config
write_site_config "$SSL_ECDH_CURVE"

# -----------------------------------------------------------------------------------
# Test config inside running Nginx container (with automatic PQ fallback if OpenSSL < 3.5)
# -----------------------------------------------------------------------------------
TEST_OUT=""
if ! TEST_OUT=$(docker exec "$CONTAINER_NAME" nginx -t 2>&1); then
    if [[ "$SSL_ECDH_CURVE" == *X25519MLKEM768* ]] && [[ "$TEST_OUT" == *X25519MLKEM768* || "$TEST_OUT" == *curve* ]]; then
        warn "OpenSSL in $CONTAINER_NAME does not support X25519MLKEM768; falling back to X25519:prime256v1:secp384r1"
        write_site_config "X25519:prime256v1:secp384r1"
        if ! TEST_OUT=$(docker exec "$CONTAINER_NAME" nginx -t 2>&1); then
            err "nginx -t failed:"
            echo "$TEST_OUT" >&2
            rollback
            exit 1
        fi
    else
        err "nginx -t failed:"
        echo "$TEST_OUT" >&2
        rollback
        exit 1
    fi
fi

ok "nginx -t passed"

# -----------------------------------------------------------------------------------
# Zero-downtime reload & post-reload health check
# -----------------------------------------------------------------------------------
if ! RELOAD_OUT=$(docker exec "$CONTAINER_NAME" nginx -s reload 2>&1); then
    err "nginx -s reload failed:"
    echo "$RELOAD_OUT" >&2
    rollback
    exit 1
fi

sleep 1
if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
    err "Container '$CONTAINER_NAME' stopped after reload!"
    rollback
    docker start "$CONTAINER_NAME" >/dev/null 2>&1 || true
    exit 1
fi

ok "Nginx reloaded cleanly without downtime (container '$CONTAINER_NAME' is running)"

# -----------------------------------------------------------------------------------
# Optional sysctl update (--sysctl)
# -----------------------------------------------------------------------------------
if [ "$APPLY_SYSCTL" = "true" ]; then
    info "Applying optimized /etc/sysctl.d/99-xhttp-sysctl.conf..."
    modprobe tcp_bbr >/dev/null 2>&1 || true
    mkdir -p /etc/sysctl.d
    cat >/etc/sysctl.d/99-xhttp-sysctl.conf <<'EOF'
# Kernel sysctl tuning for direct XHTTP/HTTP/2 (RF -> EU)
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr

net.core.rmem_max = 8388608
net.core.wmem_max = 8388608
net.core.rmem_default = 65536
net.core.wmem_default = 65536
net.ipv4.tcp_rmem = 4096 87380 8388608
net.ipv4.tcp_wmem = 4096 32768 8388608
net.ipv4.tcp_moderate_rcvbuf = 1

net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_notsent_lowat = 65536
net.ipv4.tcp_mtu_probing = 1
net.ipv4.tcp_fastopen = 0

net.ipv4.tcp_syncookies = 1
net.core.somaxconn = 4096
net.core.netdev_max_backlog = 4096
net.ipv4.tcp_max_syn_backlog = 4096

net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_max_orphans = 8192
net.ipv4.tcp_orphan_retries = 2
net.ipv4.tcp_retries2 = 8

net.ipv4.tcp_keepalive_time = 45
net.ipv4.tcp_keepalive_intvl = 10
net.ipv4.tcp_keepalive_probes = 3
EOF
    if sysctl --system >/dev/null 2>&1; then
        ok "Sysctl profile applied"
    else
        sysctl -p /etc/sysctl.d/99-xhttp-sysctl.conf >/dev/null 2>&1 || true
        warn "Sysctl profile saved (some parameters may not be supported on this VPS)"
    fi
fi

echo
ok "Done! Backup kept at: $BACKUP_DIR"
