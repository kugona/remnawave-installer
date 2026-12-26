#!/bin/bash

# ===================================================================================
#                                 CADDY CONFIGURATION
# ===================================================================================

# Layout of a Caddy directory:
#   Caddyfile           - global options, snippets and sites
#   docker-compose.yml
#   conf.d/             - extra sites imported last (emergency panel access)
#
# Modes match Angie:
#   direct - Caddy owns port 443
#   xray   - Xray owns 0.0.0.0:443 and passes everything its core cannot handle to
#            127.0.0.1:$SELFSTEAL_PORT as plain TLS (REALITY target and fallback)
#   tls    - Xray serves TLS itself with the certificate issued here and falls back
#            to 127.0.0.1:$SELFSTEAL_PORT as plain HTTP

# Global options.
#   default_sni is intentionally omitted so Caddy rejects TLS ClientHello handshakes
#   without SNI or with an unknown SNI (matching nginx/angie ssl_reject_handshake on).
#   strict_sni_host on additionally requires the HTTP Host header to match TLS SNI.
write_caddy_global_options() {
    local mode="$1"

    local protocols="h1 h2"
    # A client that negotiated h2 with Xray falls back as h2c
    if [ "$mode" = "tls" ]; then
        protocols="h1 h2 h2c"
    fi

    echo "{"
    echo "    admin off"
    echo "    auto_https disable_redirects"
    if [ "$mode" = "xray" ]; then
        echo "    https_port $SELFSTEAL_PORT"
    fi
    cat <<EOF

    # Certificates are validated over port 80 only, never through port 443
    cert_issuer acme {
        disable_tlsalpn_challenge
    }

    servers {
        protocols $protocols
        strict_sni_host on
    }
}
EOF
}

# Bcrypt hash for basic_auth, made by the same image that serves it
caddy_hash_password() {
    docker run --rm "$CADDY_IMAGE" caddy hash-password --plaintext "$1" 2>/dev/null | tail -n 1
}

# Snippets shared by the sites. The panel is protected like with Angie:
#   cookie - 403 until the secret link has been opened once
#   full   - 401 until the Basic Auth credentials have been entered once
# The panel UI sends "Authorization: Bearer" to its API, which replaces the Basic
# credentials, so both types keep the session in a cookie.
write_caddy_snippets() {
    local auth_type="$1"

    cat <<'EOF'

(panel_proxy) {
    reverse_proxy 127.0.0.1:3000 {
        header_up X-Real-IP {remote_host}
    }
}
EOF

    if [ -n "${REALITY_SPIDER_X:-}" ]; then
        cat <<EOF

(deny) {
    handle $REALITY_SPIDER_X {
        respond 401
    }
    handle {
        respond 403
    }
}

(selfsteal) {
    handle $REALITY_SPIDER_X {
        respond 401
    }
    handle {
        @static path *.css *.js *.svg *.webmanifest
        header @static Cache-Control "public, max-age=604800"
        root * /var/www/site
        file_server {
            precompressed gzip
        }
    }
}
EOF
    else
        cat <<'EOF'

(deny) {
    respond 403
}

(selfsteal) {
    @static path *.css *.js *.svg *.webmanifest
    header @static Cache-Control "public, max-age=604800"
    root * /var/www/site
    file_server {
        precompressed gzip
    }
}
EOF
    fi

    cat <<'EOF'

(subscription) {
    encode zstd gzip

    handle / {
        respond 403
    }

    handle {
        reverse_proxy 127.0.0.1:3010 {
            header_up X-Real-IP {remote_host}
        }
    }
}
EOF

    # A node serves no panel and has no panel secrets
    if [ -z "$auth_type" ]; then
        return 0
    fi

    local cookie_attrs="Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=2592000"
    local cookie="$PANEL_COOKIE_NAME=$PANEL_SECRET_KEY"

    cat <<EOF

(panel) {
    encode zstd gzip

    # OAuth providers redirect back without the cookie: SameSite=Strict withholds it on
    # cross-site navigation. Every real callback carries both "code" and "state".
    handle /oauth2/* {
        @incomplete_callback expression "{query.code} == '' || {query.state} == ''"
        respond @incomplete_callback 403

        import panel_proxy
    }

EOF

    if [ "$auth_type" = "full" ]; then
        local password_hash
        password_hash=$(caddy_hash_password "$BASIC_AUTH_PASSWORD")
        if [ -z "$password_hash" ]; then
            show_error "$(t caddy_hash_password_failed)" >&2
            return 1
        fi

        # route keeps the order as written: the cookie must not be set before basic_auth
        cat <<EOF
    handle {
        route {
            @no_session not header Cookie *$cookie*
            basic_auth @no_session bcrypt "Restricted" {
                $BASIC_AUTH_USER $password_hash
            }
            header +Set-Cookie "$cookie; $cookie_attrs"

            @basic_credentials header_regexp Authorization "(?i)^basic\s"
            request_header @basic_credentials -Authorization

            import panel_proxy
        }
    }
}
EOF
    else
        cat <<EOF
    handle {
        @secret_link query $cookie
        header @secret_link +Set-Cookie "$cookie; $cookie_attrs"

        @no_access {
            not header Cookie *$cookie*
            not query $cookie
        }
        respond @no_access 403

        import panel_proxy
    }
}
EOF
    fi
}

# Write the Caddyfile.
#   mode        - direct or xray (see above)
#   default_sni - see write_caddy_global_options, empty for none
#   sites       - "domain:snippet"
write_caddy_sites() {
    local dir="$1"
    local mode="$2"
    local auth_type="$3"
    local default_sni="$4"
    shift 4

    local site domain snippet http_hosts=""
    local caddyfile="$dir/Caddyfile"

    mkdir -p "$dir/conf.d"

    # The Caddyfile holds the panel secrets; Caddy runs as root in the container
    touch "$caddyfile"
    chmod 600 "$caddyfile"

    for site in "$@"; do
        http_hosts+="${http_hosts:+, }http://${site%%:*}"
    done

    local snippets
    snippets=$(write_caddy_snippets "$auth_type") || return 1

    {
        write_caddy_global_options "$mode"
        echo "$snippets"
        cat <<EOF

:80 {
    import deny
}

$http_hosts {
    redir https://{host}{uri} permanent
}
EOF

        for site in "$@"; do
            IFS=: read -r domain snippet <<<"$site"
            echo
            echo "https://$domain {"
            # Behind Xray only loopback is served, port 80 stays public for ACME
            if [ "$mode" = "xray" ]; then
                echo "    bind 127.0.0.1"
            fi
            echo "    import $snippet"
            echo "}"
        done

        echo
        echo "import /etc/caddy/conf.d/*.caddy"
    } >"$caddyfile"
}

# Write the Caddyfile for a VLESS TLS node: Xray owns port 443 with the certificate issued
# here and falls back to 127.0.0.1:$SELFSTEAL_PORT as plain HTTP, so Caddy serves no TLS.
write_caddy_tls_fallback_sites() {
    local dir="$1"
    local domain="$2"
    local caddyfile="$dir/Caddyfile"

    mkdir -p "$dir/conf.d"

    # Caddy issues and renews certificates only for the sites it serves, so the site on
    # $CADDY_CERT_PORT keeps the certificate for Xray. It is reachable on loopback only.
    {
        write_caddy_global_options "tls"
        cat <<EOF

(deny) {
    respond 403
}

(selfsteal) {
    @static path *.css *.js *.svg *.webmanifest
    header @static Cache-Control "public, max-age=604800"
    root * /var/www/site
    file_server {
        precompressed gzip
    }
}

:80 {
    import deny
}

http://$domain {
    redir https://{host}{uri} permanent
}

https://$domain:$CADDY_CERT_PORT {
    bind 127.0.0.1
    import deny
}

http://$domain:$SELFSTEAL_PORT {
    bind 127.0.0.1
    import selfsteal
}

http://:$SELFSTEAL_PORT {
    bind 127.0.0.1
    import deny
}
EOF
    } >"$caddyfile"
}

write_caddy_docker_compose() {
    local dir="$1"
    local mode="$2"
    local container="$3"

    local healthcheck="" site_volume=""
    if [ "$mode" != "direct" ]; then
        site_volume="            - $FALLBACK_SITE_DIR:/var/www/site:ro"$'\n'
        healthcheck="        healthcheck:
            test: [\"CMD\", \"nc\", \"-z\", \"127.0.0.1\", \"$SELFSTEAL_PORT\"]
            interval: 2s
            timeout: 5s
            retries: 15
            start_period: 5s"$'\n'
    fi

    cat >"$dir/docker-compose.yml" <<EOF
services:
    caddy:
        image: $CADDY_IMAGE
        container_name: $container
        hostname: $container
        restart: unless-stopped
        volumes:
            - ./Caddyfile:/etc/caddy/Caddyfile:ro
            - ./conf.d:/etc/caddy/conf.d:ro
${site_volume}            - $CADDY_DATA_VOLUME:/data
        network_mode: host
${healthcheck}        logging:
            driver: 'json-file'
            options:
                max-size: '100m'
                max-file: '5'

volumes:
    $CADDY_DATA_VOLUME:
        driver: local
        external: false
        name: $CADDY_DATA_VOLUME
EOF

    create_makefile "$dir"
}

# Setting up Caddy for the panel and subscription page, directly on port 443.
# No selfsteal site is served here, so a ClientHello without SNI fails like with Angie.
setup_caddy_panel_only() {
    local auth_type="$1"
    local dir="$REMNAWAVE_DIR/caddy"

    write_caddy_sites "$dir" "direct" "$auth_type" "" \
        "$PANEL_DOMAIN:panel" \
        "$SUB_DOMAIN:subscription" || return 1
    write_caddy_docker_compose "$dir" "direct" "caddy-remnawave"
}

# Setting up Caddy for All-in-One: Xray owns port 443 and falls back to Caddy
setup_caddy_all_in_one() {
    local auth_type="$1"
    local dir="$REMNAWAVE_DIR/caddy"

    install_fallback_site "$FALLBACK_SITE_DIR" || true
    write_caddy_sites "$dir" "xray" "$auth_type" "" \
        "$PANEL_DOMAIN:panel" \
        "$SUB_DOMAIN:subscription" \
        "$SELF_STEAL_DOMAIN:selfsteal" || return 1
    write_caddy_docker_compose "$dir" "xray" "caddy-remnawave"
}

# Setting up Caddy for a node: REALITY target (TCP or XHTTP) or VLESS TLS fallback
setup_caddy_selfsteal() {
    local vless_mode="$1"

    install_fallback_site "$FALLBACK_SITE_DIR" || true
    if [ "$vless_mode" = "tls" ]; then
        write_caddy_tls_fallback_sites "$SELFSTEAL_DIR" "$SELF_STEAL_DOMAIN"
    else
        write_caddy_sites "$SELFSTEAL_DIR" "xray" "" "" \
            "$SELF_STEAL_DOMAIN:selfsteal"
    fi
    write_caddy_docker_compose "$SELFSTEAL_DIR" "xray" "caddy-selfsteal"
}

# Wait for the first issuance. Caddy keeps retrying on its own, so a timeout (usually
# DNS or port 80 not ready yet) is a warning rather than a reason to stop the install.
wait_for_caddy_certificates() {
    local dir="$1"
    shift

    local pending=("$@") still_pending domain
    local max_wait=180 poll=3 elapsed=0

    show_info "$(t waiting_for_certificates)" "$ORANGE"

    while true; do
        still_pending=()
        for domain in "${pending[@]}"; do
            if ! docker compose -f "$dir/docker-compose.yml" exec -T caddy \
                test -s "$CADDY_CERT_DIR/$domain/$domain.crt" >/dev/null 2>&1; then
                still_pending+=("$domain")
            fi
        done
        pending=("${still_pending[@]}")

        if [ ${#pending[@]} -eq 0 ]; then
            show_success "$(t certificates_ready)"
            return 0
        fi
        if [ $elapsed -ge $max_wait ]; then
            show_warning "$(t certificates_timeout) ${pending[*]}"
            show_warning "$(t certificates_timeout_hint) cd $dir && docker compose logs caddy"
            docker compose -f "$dir/docker-compose.yml" logs --no-log-prefix --tail=200 caddy 2>&1 |
                grep -E '"level":"(error|warn)"' | tail -n 10
            return 1
        fi

        sleep $poll
        ((elapsed += poll))
    done
}
