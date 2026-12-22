#!/bin/bash

# ===================================================================================
#                                WEB SERVER SELECTION
# ===================================================================================

# Ask which web server serves the domains and issues the certificates
select_web_server() {
    echo -e "${BOLD_BLUE}$(t web_server_title)${NC}"
    echo
    echo -e "  ${BOLD_GREEN}1)${NC} Angie"
    echo -e "     ${YELLOW}$(t web_server_angie_desc)${NC}"
    echo
    echo -e "  ${BOLD_GREEN}2)${NC} Caddy"
    echo -e "     ${YELLOW}$(t web_server_caddy_desc)${NC}"
    echo

    while true; do
        read -p "$(echo -e "${ORANGE}$(t main_menu_select_option) ${NC}")" choice
        case $choice in
        1)
            WEB_SERVER="angie"
            break
            ;;
        2)
            WEB_SERVER="caddy"
            break
            ;;
        *)
            echo -e "${BOLD_RED}$(t error_invalid_choice)${NC}"
            ;;
        esac
    done
    echo
}

web_server_title() {
    if [ "$WEB_SERVER" = "caddy" ]; then
        echo "Caddy"
    elif [ "$WEB_SERVER" = "nginx" ]; then
        echo "Nginx"
    elif [ "$WEB_SERVER" = "traefik" ]; then
        echo "Traefik"
    else
        echo "Angie"
    fi
}

# Web server of an existing panel install
detect_panel_web_server() {
    if [ -f "$REMNAWAVE_DIR/caddy/docker-compose.yml" ]; then
        echo "caddy"
    else
        echo "angie"
    fi
}

setup_web_server_panel_only() {
    local auth_type="$1"

    if [ "$WEB_SERVER" = "caddy" ]; then
        setup_caddy_panel_only "$auth_type"
    else
        setup_angie_panel_only "$auth_type"
    fi
}

setup_web_server_all_in_one() {
    local auth_type="$1"

    if [ "$WEB_SERVER" = "caddy" ]; then
        setup_caddy_all_in_one "$auth_type"
    else
        setup_angie_all_in_one "$auth_type"
    fi
}

start_web_server() {
    if ! start_container "$REMNAWAVE_DIR/$WEB_SERVER" "$(web_server_title)"; then
        show_error "$(t services_installation_stopped)"
        exit 1
    fi
}

# Wait for the panel and subscription certificates, plus selfsteal for All-in-One.
# A timeout is only a warning: the web server keeps retrying and the install goes on.
wait_for_panel_certificates() {
    local with_selfsteal="$1"
    local dir="$REMNAWAVE_DIR/$WEB_SERVER"

    if [ "$WEB_SERVER" = "caddy" ]; then
        local domains=("$PANEL_DOMAIN" "$SUB_DOMAIN")
        if [ "$with_selfsteal" = "true" ]; then
            domains+=("$SELF_STEAL_DOMAIN")
        fi
        wait_for_caddy_certificates "$dir" "${domains[@]}" || true
    else
        local clients=("panel" "subscription")
        if [ "$with_selfsteal" = "true" ]; then
            clients+=("selfsteal")
        fi
        wait_for_angie_certificates "$dir" "${clients[@]}" || true
    fi
}

# Certificate volume and the files Xray reads on a VLESS TLS node.
# Xray reloads certificate files every hour, so renewals need no restart.
node_tls_cert_volume() {
    if [ "$WEB_SERVER" = "caddy" ]; then
        echo "$CADDY_DATA_VOLUME"
    else
        echo "$ANGIE_ACME_VOLUME"
    fi
}

node_tls_cert_mount() {
    if [ "$WEB_SERVER" = "caddy" ]; then
        echo "$CADDY_DATA_VOLUME:$CADDY_NODE_DATA_DIR:ro"
    else
        echo "$ANGIE_ACME_VOLUME:$ANGIE_ACME_DIR:ro"
    fi
}

# Prints "certificate key" as seen inside the remnanode container
node_tls_cert_files() {
    local domain="$1"

    if [ "$WEB_SERVER" = "caddy" ]; then
        local cert_dir="$CADDY_NODE_DATA_DIR${CADDY_CERT_DIR#/data}/$domain"
        echo "$cert_dir/$domain.crt $cert_dir/$domain.key"
    else
        echo "$ANGIE_ACME_DIR/selfsteal/certificate.pem $ANGIE_ACME_DIR/selfsteal/private.key"
    fi
}
