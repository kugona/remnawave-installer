#!/bin/bash

# ===================================================================================
#                              INSTALLATION OF STEAL ONESELF SITE (Node-Only)
# ===================================================================================

# SELFSTEAL_PORT is defined in constants.sh

# vless_mode - reality (web server serves TLS for REALITY), tls (Xray serves TLS itself),
#              or xhttp (web server owns port 443 and reverse-proxies XHTTP to 127.0.0.1:$SELFSTEAL_PORT)
setup_selfsteal() {
    local vless_mode="${1:-reality}"

    mkdir -p "$SELFSTEAL_DIR"
    cd "$SELFSTEAL_DIR"

    if [ "$WEB_SERVER" = "caddy" ]; then
        setup_caddy_selfsteal "$vless_mode" "${XHTTP_PATH:-}"
    else
        write_angie_base_config "$SELFSTEAL_DIR"
        if [ "$vless_mode" = "tls" ]; then
            write_angie_tls_fallback_sites "$SELFSTEAL_DIR" "selfsteal" "$SELF_STEAL_DOMAIN"
            write_angie_docker_compose "$SELFSTEAL_DIR" "xray" "angie-selfsteal"
        elif [ "$vless_mode" = "xhttp" ]; then
            write_angie_xhttp_snippet "$SELFSTEAL_DIR" "$XHTTP_PATH"
            write_angie_sites "$SELFSTEAL_DIR" "direct" "selfsteal:$SELF_STEAL_DOMAIN:xhttp"
            write_angie_docker_compose "$SELFSTEAL_DIR" "direct" "angie-selfsteal"
        else
            write_angie_sites "$SELFSTEAL_DIR" "xray" "selfsteal:$SELF_STEAL_DOMAIN:deny"
            write_angie_docker_compose "$SELFSTEAL_DIR" "xray" "angie-selfsteal"
        fi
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
        echo
    fi
}
