#!/bin/bash

# ===================================================================================
#                              INSTALLATION OF STEAL ONESELF SITE (Node-Only)
# ===================================================================================

# SELFSTEAL_PORT is defined in constants.sh

# vless_mode - reality or xhttp (web server serves TLS+H2 on 127.0.0.1:$SELFSTEAL_PORT as REALITY target)
#              reality-traefik (Traefik serves TLS+H2 on 127.0.0.1:$SELFSTEAL_PORT with TRAEFIK DEFAULT CERT, no domain)
#              tls (Xray serves TLS itself and falls back to plain HTTP)
#              or xhttp-nginx (Nginx serves TLS 1.3 + HTTP/2 on port 443 and proxies XHTTP to Xray UDS)
setup_selfsteal() {
    local vless_mode="${1:-reality}"

    mkdir -p "$SELFSTEAL_DIR"
    cd "$SELFSTEAL_DIR"

    if [ "$vless_mode" = "xhttp-nginx" ]; then
        setup_nginx_xhttp_selfsteal
        return
    fi

    if [ "$vless_mode" = "reality-traefik" ]; then
        setup_traefik_selfsteal
        return
    fi

    if [ "$WEB_SERVER" = "caddy" ]; then
        setup_caddy_selfsteal "$vless_mode"
    else
        install_fallback_site "$FALLBACK_SITE_DIR" || true
        write_angie_base_config "$SELFSTEAL_DIR"
        if [ "$vless_mode" = "tls" ]; then
            write_angie_tls_fallback_sites "$SELFSTEAL_DIR" "selfsteal" "$SELF_STEAL_DOMAIN"
        else
            write_angie_sites "$SELFSTEAL_DIR" "xray" "selfsteal:$SELF_STEAL_DOMAIN:selfsteal"
        fi
        write_angie_docker_compose "$SELFSTEAL_DIR" "xray" "angie-selfsteal"
    fi

    if ! start_container "$SELFSTEAL_DIR" "$(web_server_title)"; then
        show_error "$(t selfsteal_installation_stopped)"
        exit 1
    fi

    local certificates_ready=true
    if [ "$WEB_SERVER" = "caddy" ]; then
        wait_for_caddy_certificates "$SELFSTEAL_DIR" "$SELF_STEAL_DOMAIN" || certificates_ready=false
    else
        wait_for_angie_certificates "$SELFSTEAL_DIR" "selfsteal" || certificates_ready=false
    fi
    if [ "$certificates_ready" = "false" ] && [ "$vless_mode" = "tls" ]; then
        show_warning "$(t node_tls_certificate_missing)"
    fi

    WEB_SERVER_STATUS=$(docker compose ps --services --filter "status=running" | grep -q "$WEB_SERVER" && echo "running" || echo "stopped")

    if [ "$WEB_SERVER_STATUS" = "running" ]; then
        echo -e "${LIGHT_GREEN}$(t selfsteal_domain_info) ${BOLD_GREEN}$SELF_STEAL_DOMAIN${NC}"
        echo -e "${LIGHT_GREEN}$(t selfsteal_directory_info) ${BOLD_GREEN}$SELFSTEAL_DIR${NC}"
        echo -e "${LIGHT_GREEN}$(t nginx_site_directory_info) ${BOLD_GREEN}$FALLBACK_SITE_DIR${NC}"
        echo
    fi
}
