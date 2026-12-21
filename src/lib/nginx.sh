#!/bin/bash

# ===================================================================================
#                            NGINX XHTTP DIRECT CONFIGURATION
# ===================================================================================

# Binding [::] fails on hosts with IPv6 disabled, hence the check.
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

write_nginx_base_config() {
    local dir="$1"

    mkdir -p "$dir/conf.d"

    cat >"$dir/nginx.conf" <<'EOF'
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
    gzip_comp_level 4;
    gzip_min_length 1024;
    gzip_types text/plain text/css application/javascript application/json image/svg+xml;

    include /etc/nginx/conf.d/*.conf;
}
EOF
}

write_nginx_acme_bootstrap_site() {
    local dir="$1"

    cat >"$dir/conf.d/xhttp.conf" <<EOF
server {
$(nginx_http_listens " default_server")
    server_name _;

    location ^~ /.well-known/acme-challenge/ {
        root /var/www/certbot;
        default_type "text/plain";
    }

    location / {
        return 404;
    }
}
EOF
}

write_nginx_xhttp_site() {
    local output_file="$1"
    local domain="$2"
    local xhttp_path="$3"

    cat >"$output_file" <<EOF
upstream xray_xhttp {
    server unix:/dev/shm/xray-xhttp.sock;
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
    server_name $domain;

    location ^~ /.well-known/acme-challenge/ {
        root /var/www/certbot;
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
    server_name $domain;

    ssl_certificate     /etc/letsencrypt/live/$domain/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/$domain/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305;
    ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1:secp384r1;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:XHTTP_SSL:4m;
    ssl_session_timeout 30m;
    ssl_session_tickets off;
    ssl_buffer_size 8k;

    http2_max_concurrent_streams 128;
    http2_body_preread_size 1m;
    http2_chunk_size 8k;

    root /var/www/site;
    index index.html;

    location / {
        try_files \$uri \$uri/ =404;
    }

    location @stub_404 {
        return 404;
    }

    location = $xhttp_path {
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

write_nginx_docker_compose() {
    local dir="$1"
    local container="$2"

    cat >"$dir/docker-compose.yml" <<EOF
services:
    nginx:
        image: $NGINX_IMAGE
        container_name: $container
        hostname: $container
        restart: unless-stopped
        ulimits:
            nofile:
                soft: 32768
                hard: 32768
        volumes:
            - ./nginx.conf:/etc/nginx/nginx.conf:ro
            - ./conf.d:/etc/nginx/conf.d:ro
            - /dev/shm:/dev/shm
            - /etc/letsencrypt:/etc/letsencrypt:ro
            - $NGINX_CERTBOT_DIR:/var/www/certbot:ro
            - $NGINX_SITE_DIR:/var/www/site:ro
        network_mode: host
        logging:
            driver: 'json-file'
            options:
                max-size: '100m'
                max-file: '5'
EOF

    create_makefile "$dir"
}

ensure_certbot_installed() {
    if command -v certbot >/dev/null 2>&1; then
        return 0
    fi

    show_info "$(t nginx_installing_certbot)" "$ORANGE"
    if ! sudo apt-get update -qq || ! sudo DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get install -y --no-install-recommends certbot >/dev/null 2>&1; then
        show_error "$(t nginx_certbot_install_failed)"
        return 1
    fi
    show_success "$(t nginx_certbot_installed)"
    return 0
}

ensure_nginx_directories() {
    mkdir -p /etc/letsencrypt "$NGINX_CERTBOT_DIR" "$NGINX_SITE_DIR"
    chmod 755 "$NGINX_CERTBOT_DIR" "$NGINX_SITE_DIR"

    if [ ! -f "$NGINX_SITE_DIR/index.html" ]; then
        cat >"$NGINX_SITE_DIR/index.html" <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Welcome</title>
</head>
<body>
    <h1>Welcome</h1>
</body>
</html>
EOF
    fi
}

install_nginx_certbot_deploy_hook() {
    local hook_dir="/etc/letsencrypt/renewal-hooks/deploy"
    local hook_file="$hook_dir/reload-nginx-selfsteal.sh"

    mkdir -p "$hook_dir"
    sed 's/^    //' >"$hook_file" <<'EOF'
    #!/bin/bash
    if docker ps --format '{{.Names}}' 2>/dev/null | grep -q '^nginx-selfsteal$'; then
        docker exec nginx-selfsteal nginx -s reload >/dev/null 2>&1 || true
    fi
EOF
    chmod +x "$hook_file"
}

issue_nginx_xhttp_certificate() {
    local domain="$1"
    local cert_dir="/etc/letsencrypt/live/$domain"
    local certbot_log

    install_nginx_certbot_deploy_hook
    systemctl enable --now certbot.timer >/dev/null 2>&1 || true

    if [ -s "$cert_dir/fullchain.pem" ] && [ -s "$cert_dir/privkey.pem" ]; then
        show_success "$(t certificates_ready)"
        return 0
    fi

    while true; do
        show_info "$(t waiting_for_certificates) ($domain)" "$ORANGE"
        certbot_log=$(mktemp /tmp/certbot-XXXX.log)
        if certbot certonly --webroot -w "$NGINX_CERTBOT_DIR" \
            --cert-name "$domain" \
            --non-interactive --agree-tos --register-unsafely-without-email \
            -d "$domain" >"$certbot_log" 2>&1 &&
            [ -s "$cert_dir/fullchain.pem" ] && [ -s "$cert_dir/privkey.pem" ]; then
            rm -f "$certbot_log"
            show_success "$(t certificates_ready)"
            return 0
        fi

        show_warning "$(t certificates_timeout) $domain"
        tail -n 15 "$certbot_log" >&2 || true
        rm -f "$certbot_log"
        echo

        if ! prompt_yes_no "$(t nginx_certbot_retry_prompt)" "$ORANGE"; then
            return 1
        fi
    done
}

setup_nginx_xhttp_selfsteal() {
    local cert_dir="/etc/letsencrypt/live/$SELF_STEAL_DOMAIN"
    NGINX_HTTPS_READY=false

    if ! ensure_certbot_installed; then
        show_error "$(t selfsteal_installation_stopped)"
        exit 1
    fi

    ensure_nginx_directories
    write_nginx_base_config "$SELFSTEAL_DIR"
    write_nginx_docker_compose "$SELFSTEAL_DIR" "nginx-selfsteal"

    if [ -s "$cert_dir/fullchain.pem" ] && [ -s "$cert_dir/privkey.pem" ]; then
        install_nginx_certbot_deploy_hook
        systemctl enable --now certbot.timer >/dev/null 2>&1 || true
        write_nginx_xhttp_site "$SELFSTEAL_DIR/conf.d/xhttp.conf" "$SELF_STEAL_DOMAIN" "$XHTTP_PATH"
        if ! start_container "$SELFSTEAL_DIR" "Nginx"; then
            show_error "$(t selfsteal_installation_stopped)"
            exit 1
        fi
        show_success "$(t certificates_ready)"
        NGINX_HTTPS_READY=true
    else
        write_nginx_acme_bootstrap_site "$SELFSTEAL_DIR"
        if ! start_container "$SELFSTEAL_DIR" "Nginx"; then
            show_error "$(t selfsteal_installation_stopped)"
            exit 1
        fi

        if ! wait_for_web_server 15 80; then
            show_error "$(t selfsteal_installation_stopped)"
            exit 1
        fi

        if issue_nginx_xhttp_certificate "$SELF_STEAL_DOMAIN"; then
            write_nginx_xhttp_site "$SELFSTEAL_DIR/conf.d/xhttp.conf" "$SELF_STEAL_DOMAIN" "$XHTTP_PATH"
            if docker exec nginx-selfsteal nginx -t >/dev/null 2>&1 && docker exec nginx-selfsteal nginx -s reload >/dev/null 2>&1; then
                NGINX_HTTPS_READY=true
            else
                show_error "$(t nginx_config_test_failed)"
                docker exec nginx-selfsteal nginx -t || true
                exit 1
            fi
        else
            write_nginx_xhttp_site "$SELFSTEAL_DIR/conf.d/xhttp.conf.pending" "$SELF_STEAL_DOMAIN" "$XHTTP_PATH"
            show_warning "$(t nginx_certbot_retry_hint)"
            echo -e "${YELLOW}certbot certonly --webroot -w $NGINX_CERTBOT_DIR --cert-name $SELF_STEAL_DOMAIN --non-interactive --agree-tos --register-unsafely-without-email -d $SELF_STEAL_DOMAIN && mv $SELFSTEAL_DIR/conf.d/xhttp.conf.pending $SELFSTEAL_DIR/conf.d/xhttp.conf && docker exec nginx-selfsteal nginx -s reload${NC}"
            echo
        fi
    fi

    WEB_SERVER_STATUS=$(docker compose -f "$SELFSTEAL_DIR/docker-compose.yml" ps --services --filter "status=running" | grep -q "nginx" && echo "running" || echo "stopped")

    if [ "$WEB_SERVER_STATUS" = "running" ]; then
        echo -e "${LIGHT_GREEN}$(t selfsteal_domain_info) ${BOLD_GREEN}$SELF_STEAL_DOMAIN${NC}"
        echo -e "${LIGHT_GREEN}$(t selfsteal_directory_info) ${BOLD_GREEN}$SELFSTEAL_DIR${NC}"
        echo -e "${LIGHT_GREEN}$(t nginx_site_directory_info) ${BOLD_GREEN}$NGINX_SITE_DIR${NC}"
        echo
    fi
}
