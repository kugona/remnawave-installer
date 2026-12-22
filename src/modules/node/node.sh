# ===================================================================================
#                              REMNAWAVE NODE INSTALLATION (Node-Only)
# ===================================================================================

# Generate a realistic REST API v2 endpoint path with high entropy (e.g. /api/v2/projects/7f3a9c2e/events/)
generate_xhttp_api_path() {
    local resources=(
        "projects" "workspaces" "channels" "services"
        "pipelines" "clients" "streams" "accounts"
        "analytics" "telemetry" "sessions" "deployments"
    )
    local actions=(
        "events" "sync" "ingest" "batch"
        "collect" "metrics" "dispatch" "updates"
        "heartbeat" "reports" "upload" "commit"
    )

    local r_idx a_idx slug
    r_idx=$(( 10#$(od -An -N2 -tu2 /dev/urandom | tr -d ' \t\n') % ${#resources[@]} ))
    a_idx=$(( 10#$(od -An -N2 -tu2 /dev/urandom | tr -d ' \t\n') % ${#actions[@]} ))
    slug=$(openssl rand -hex 4)

    echo "/api/v2/${resources[$r_idx]}/${slug}/${actions[$a_idx]}/"
}

# Select REALITY deployment branch: self-steal with domain or domainless Traefik
select_node_reality_mode() {
    echo -e "${BOLD_BLUE}$(t node_reality_mode_title)${NC}"
    echo
    echo -e "  ${BOLD_GREEN}1)${NC} $(t node_reality_mode_selfsteal)"
    echo -e "     ${YELLOW}$(t node_reality_mode_selfsteal_desc)${NC}"
    echo
    echo -e "  ${BOLD_GREEN}2)${NC} $(t node_reality_mode_traefik)"
    echo -e "     ${YELLOW}$(t node_reality_mode_traefik_desc)${NC}"
    echo

    while true; do
        read -p "$(echo -e "${ORANGE}$(t main_menu_select_option) ${NC}")" reality_choice
        case $reality_choice in
        1)
            NODE_VLESS_MODE="reality"
            REALITY_SPIDER_X="/$(openssl rand -hex 8)"
            break
            ;;
        2)
            NODE_VLESS_MODE="reality-traefik"
            WEB_SERVER="traefik"
            REALITY_SPIDER_X="/$(openssl rand -hex 8)"
            break
            ;;
        *)
            echo -e "${BOLD_RED}$(t error_invalid_choice)${NC}"
            ;;
        esac
    done
    echo
}

# Select which VLESS transport the web server is set up for
select_node_vless_mode() {
    echo -e "${BOLD_BLUE}$(t node_vless_mode_title)${NC}"
    echo
    echo -e "  ${BOLD_GREEN}1)${NC} $(t node_vless_mode_reality)"
    echo -e "     ${YELLOW}$(t node_vless_mode_reality_desc)${NC}"
    echo
    echo -e "  ${BOLD_GREEN}2)${NC} $(t node_vless_mode_tls)"
    echo -e "     ${YELLOW}$(t node_vless_mode_tls_desc)${NC}"
    echo
    echo -e "  ${BOLD_GREEN}3)${NC} $(t node_vless_mode_xhttp)"
    echo -e "     ${YELLOW}$(t node_vless_mode_xhttp_desc)${NC}"
    echo
    echo -e "  ${BOLD_GREEN}4)${NC} $(t node_vless_mode_xhttp_nginx)"
    echo -e "     ${YELLOW}$(t node_vless_mode_xhttp_nginx_desc)${NC}"
    echo

    while true; do
        read -p "$(echo -e "${ORANGE}$(t main_menu_select_option) ${NC}")" choice
        case $choice in
        1)
            echo
            select_node_reality_mode
            return
            ;;
        2)
            NODE_VLESS_MODE="tls"
            break
            ;;
        3)
            NODE_VLESS_MODE="xhttp"
            XHTTP_PATH=$(generate_xhttp_api_path)
            break
            ;;
        4)
            NODE_VLESS_MODE="xhttp-nginx"
            WEB_SERVER="nginx"
            XHTTP_PATH=$(generate_xhttp_api_path)
            break
            ;;
        *)
            echo -e "${BOLD_RED}$(t error_invalid_choice)${NC}"
            ;;
        esac
    done
    echo
}

# Create docker-compose for Node
create_node_docker_compose() {
    local certificate="$1"
    local vless_mode="${2:-reality}"

    # VLESS TLS: Xray reads the certificate the web server issues and renews
    local acme_volume="" acme_volume_definition="" extra_env=""
    if [ "$vless_mode" = "tls" ]; then
        local cert_volume=$(node_tls_cert_volume)
        acme_volume="            - $(node_tls_cert_mount)"$'\n'
        acme_volume_definition="
volumes:
    $cert_volume:
        external: true
        name: $cert_volume"
    elif [ "$vless_mode" = "xhttp-nginx" ]; then
        local total_ram_mb gomemlimit_mb
        total_ram_mb=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo 2>/dev/null || echo 1024)
        gomemlimit_mb=$((total_ram_mb / 4))
        if [ "$gomemlimit_mb" -lt 128 ]; then
            gomemlimit_mb=128
        elif [ "$gomemlimit_mb" -gt 1024 ]; then
            gomemlimit_mb=1024
        fi
        extra_env="            - GOMEMLIMIT=${gomemlimit_mb}MiB"$'\n'"            - GOGC=50"$'\n'
    fi

    mkdir -p "$REMNANODE_DIR"
    cd "$REMNANODE_DIR"

    cat >docker-compose.yml <<EOF
services:
    remnanode:
        container_name: remnanode
        hostname: remnanode
        image: remnawave/node:$REMNAWAVE_NODE_TAG
        network_mode: host
        restart: always
        cap_add:
            - NET_ADMIN
        ulimits:
            nofile:
                soft: 1048576
                hard: 1048576
        environment:
            - NODE_PORT=$NODE_PORT
            - SECRET_KEY=$certificate
${extra_env}        volumes:
            - /dev/shm:/dev/shm
            - /var/log/remnanode:/var/log/remnanode
${acme_volume}        logging:
            driver: 'json-file'
            options:
                max-size: '100m'
                max-file: '5'
${acme_volume_definition}
EOF

    create_makefile "$REMNANODE_DIR"
}

collect_node_selfsteal_domain() {
    SELF_STEAL_DOMAIN=$(prompt_domain "$(t node_enter_selfsteal_domain)" "$ORANGE" true false false)
}

check_node_ports() {
    # Check required Node API port 2222
    if NODE_PORT=$(check_required_port "2222"); then
        show_info "$(t config_node_port_available)"
    else
        show_error "$(t node_port_2222_in_use)"
        show_error "$(t node_separate_port_2222)"
        show_error "$(t node_free_port_2222)"
        show_error "$(t node_cannot_continue_2222)"
        exit 1
    fi
}

# Collect SSL certificate for node
collect_node_ssl_certificate() {
    while true; do
        echo -e "${ORANGE}$(t node_enter_ssl_cert) ${NC}"
        CERTIFICATE=""
        while IFS= read -r line; do
            if [ -z "$line" ]; then
                if [ -n "$CERTIFICATE" ]; then
                    break
                fi
            else
                CERTIFICATE="${CERTIFICATE}${line}"
            fi
        done

        # Validate SSL certificate format
        if validate_ssl_certificate "$CERTIFICATE"; then
            echo -e "${BOLD_GREEN}$(t node_ssl_cert_valid)${NC}"
            echo
            break
        else
            echo -e "${BOLD_RED}$(t node_ssl_cert_invalid)${NC}"
            echo -e "${YELLOW}$(t node_ssl_cert_expected)${NC}"
            echo
        fi
    done
}

collect_panel_ip() {
    while true; do
        PANEL_IP=$(simple_read_domain_or_ip "$(t node_enter_panel_ip)" "" "ip_only")
        if [ -n "$PANEL_IP" ]; then
            break
        fi
    done
}

allow_ufw_node_port_from_panel_ip() {
    echo "$(t node_allow_connections)"
    echo
    ufw allow from "$PANEL_IP" to any port 2222 proto tcp
    echo
    ufw reload >/dev/null 2>&1
}

# Start node container and show results
start_node_and_show_results() {
    local wait_port="$SELFSTEAL_PORT"
    if [ "$NODE_VLESS_MODE" = "xhttp-nginx" ]; then
        if [ "${NGINX_HTTPS_READY:-false}" = "true" ]; then
            wait_port="443"
        else
            wait_port="80"
        fi
    fi

    # Wait for the web server before starting Node
    if ! wait_for_web_server 30 "$wait_port"; then
        exit 1
    fi

    if ! start_container "$REMNANODE_DIR" "Remnawave Node"; then
        show_error "$(t services_installation_stopped)"
        exit 1
    fi

    echo -e "${LIGHT_GREEN}$(t node_port_info) ${BOLD_GREEN}$NODE_PORT${NC}"
    echo -e "${LIGHT_GREEN}$(t node_directory_info) ${BOLD_GREEN}$REMNANODE_DIR${NC}"
    echo
}

# Print the inbound to use in the panel's config profile for a VLESS REALITY self-steal node (with no-SNI support)
show_node_reality_inbound() {
    local private_key="<privKey>"
    local public_key=""
    local keys_result=""
    if keys_result=$(generate_vless_keys 2>/dev/null) && [ -n "$keys_result" ]; then
        private_key="${keys_result%%:*}"
        public_key="${keys_result#*:}"
    fi
    local short_id
    short_id=$(openssl rand -hex 8)

    echo -e "${BOLD_GREEN}$(t node_reality_profile_title)${NC}"
    echo -e "${YELLOW}$(t node_reality_profile_hint)${NC}"
    echo
    cat <<EOF
{
  "tag": "INBOUND-<LOC_NAME>-VLESS",
  "port": 443,
  "listen": "0.0.0.0",
  "protocol": "vless",
  "settings": {
    "flow": "xtls-rprx-vision",
    "clients": [],
    "decryption": "none"
  },
  "sniffing": {
    "enabled": true,
    "destOverride": [
      "http",
      "tls",
      "quic"
    ]
  },
  "streamSettings": {
    "network": "raw",
    "security": "reality",
    "tcpSettings": {
      "acceptProxyProtocol": false
    },
    "realitySettings": {
      "dest": "$SELFSTEAL_PORT",
      "show": false,
      "xver": 0,
      "minClientVer": "0.0.0",
      "spiderX": "$REALITY_SPIDER_X",
      "shortIds": [
        "$short_id"
      ],
      "privateKey": "$private_key",
      "serverNames": [
        "",
        "$SELF_STEAL_DOMAIN"
      ]
    }
  }
}
EOF
    echo
    echo -e "${YELLOW}$(t node_reality_profile_host) ${BOLD_GREEN}$SELF_STEAL_DOMAIN${NC}"
    if [ -n "$public_key" ]; then
        echo -e "${YELLOW}$(t node_xhttp_profile_pbk) ${BOLD_GREEN}$public_key${NC}"
    fi
    echo -e "${YELLOW}$(t node_xhttp_profile_sid) ${BOLD_GREEN}$short_id${NC}"
    echo -e "${YELLOW}$(t node_reality_profile_spiderx) ${BOLD_GREEN}$REALITY_SPIDER_X${NC} ${YELLOW}(HTTP 401)${NC}"
    echo
}

# Print the inbound and outbound/host settings for a domainless VLESS REALITY (Traefik) node
show_node_reality_traefik_inbound() {
    local private_key="<privKey>"
    local public_key=""
    local keys_result=""
    if keys_result=$(generate_vless_keys 2>/dev/null) && [ -n "$keys_result" ]; then
        private_key="${keys_result%%:*}"
        public_key="${keys_result#*:}"
    fi
    local short_id
    short_id=$(openssl rand -hex 8)

    local server_ip
    server_ip=$(curl -s -4 --max-time 5 ifconfig.me || curl -s -4 --max-time 5 api.ipify.org || curl -s -4 --max-time 5 ipinfo.io/ip || true)
    if ! [[ "$server_ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        server_ip="<SERVER_IP>"
    fi

    local random_ip
    random_ip="$(( (RANDOM % 200) + 20 )).$(( RANDOM % 256 )).$(( RANDOM % 256 )).$(( (RANDOM % 254) + 1 ))"

    echo -e "${BOLD_GREEN}$(t node_reality_traefik_profile_title)${NC}"
    echo -e "${YELLOW}$(t node_reality_traefik_profile_hint)${NC}"
    echo
    cat <<EOF
{
  "tag": "INBOUND-<LOC_NAME>-VLESS",
  "port": 443,
  "listen": "0.0.0.0",
  "protocol": "vless",
  "settings": {
    "flow": "xtls-rprx-vision",
    "clients": [],
    "decryption": "none"
  },
  "sniffing": {
    "enabled": true,
    "destOverride": [
      "http",
      "tls",
      "quic"
    ]
  },
  "streamSettings": {
    "network": "raw",
    "security": "reality",
    "tcpSettings": {
      "acceptProxyProtocol": false
    },
    "realitySettings": {
      "dest": "$SELFSTEAL_PORT",
      "show": false,
      "xver": 0,
      "minClientVer": "0.0.0",
      "spiderX": "$REALITY_SPIDER_X",
      "shortIds": [
        "$short_id"
      ],
      "privateKey": "$private_key",
      "serverNames": [
        ""
      ]
    }
  }
}
EOF
    echo
    echo -e "${BOLD_GREEN}$(t node_reality_traefik_host_title)${NC}"
    echo -e "  ${YELLOW}address:${NC}              ${BOLD_GREEN}$server_ip${NC}"
    echo -e "  ${YELLOW}port:${NC}                 ${BOLD_GREEN}443${NC}"
    echo -e "  ${YELLOW}serverName (SNI):${NC}     ${BOLD_GREEN}$random_ip${NC} ${YELLOW}$(t node_reality_traefik_sni_hint)${NC}"
    echo -e "  ${YELLOW}flow:${NC}                 ${BOLD_GREEN}xtls-rprx-vision${NC}"
    if [ -n "$public_key" ]; then
        echo -e "  ${YELLOW}Public Key (pbk):${NC}     ${BOLD_GREEN}$public_key${NC}"
    fi
    echo -e "  ${YELLOW}Short ID (sid):${NC}       ${BOLD_GREEN}$short_id${NC}"
    echo -e "  ${YELLOW}SpiderX:${NC}              ${BOLD_GREEN}$REALITY_SPIDER_X${NC} ${YELLOW}(HTTP 401)${NC}"
    echo
}

# Print the inbound to use in the panel's config profile for a VLESS TLS node
show_node_tls_inbound() {
    local cert_file key_file
    read -r cert_file key_file <<<"$(node_tls_cert_files "$SELF_STEAL_DOMAIN")"

    echo -e "${BOLD_GREEN}$(t node_tls_profile_title)${NC}"
    echo -e "${YELLOW}$(t node_tls_profile_hint)${NC}"
    echo
    cat <<EOF
{
  "tag": "VLESS_TLS",
  "port": 443,
  "protocol": "vless",
  "settings": {
    "clients": [],
    "decryption": "none",
    "fallbacks": [
      { "dest": "127.0.0.1:$SELFSTEAL_PORT", "xver": 0 }
    ]
  },
  "sniffing": {
    "enabled": true,
    "destOverride": ["http", "tls", "quic"]
  },
  "streamSettings": {
    "network": "tcp",
    "security": "tls",
    "tlsSettings": {
      "serverName": "$SELF_STEAL_DOMAIN",
      "alpn": ["h2", "http/1.1"],
      "certificates": [
        {
          "certificateFile": "$cert_file",
          "keyFile": "$key_file"
        }
      ]
    }
  }
}
EOF
    echo
    echo -e "${YELLOW}$(t node_tls_profile_host) ${BOLD_GREEN}$SELF_STEAL_DOMAIN${NC}"
    echo
}

# Print the inbound to use in the panel's config profile for a VLESS XHTTP + REALITY node
show_node_xhttp_inbound() {
    local private_key="<PRIVATE_KEY>"
    local public_key=""
    local keys_result=""
    if keys_result=$(generate_vless_keys 2>/dev/null) && [ -n "$keys_result" ]; then
        private_key="${keys_result%%:*}"
        public_key="${keys_result#*:}"
    fi
    local short_id
    short_id=$(openssl rand -hex 8)

    echo -e "${BOLD_GREEN}$(t node_xhttp_profile_title)${NC}"
    echo -e "${YELLOW}$(t node_xhttp_profile_hint)${NC}"
    echo
    cat <<EOF
{
  "tag": "VLESS_XHTTP_REALITY",
  "port": 443,
  "protocol": "vless",
  "settings": {
    "clients": [],
    "decryption": "none"
  },
  "sniffing": {
    "enabled": true,
    "destOverride": ["http", "tls", "quic"]
  },
  "streamSettings": {
    "network": "xhttp",
    "security": "reality",
    "realitySettings": {
      "show": false,
      "target": "127.0.0.1:$SELFSTEAL_PORT",
      "xver": 0,
      "minClientVer": "0.0.0",
      "serverNames": [
        "$SELF_STEAL_DOMAIN"
      ],
      "privateKey": "$private_key",
      "shortIds": [
        "$short_id"
      ]
    },
    "xhttpSettings": {
      "host": "$SELF_STEAL_DOMAIN",
      "path": "$XHTTP_PATH",
      "mode": "auto",
      "xPaddingBytes": "100-1000",
      "noSSEHeader": false,
      "sessionIDPlacement": "path",
      "sessionIDTable": "Base62",
      "sessionIDLength": "16-32",
      "scMaxEachPostBytes": 1000000,
      "scStreamUpServerSecs": "20-80"
    }
  }
}
EOF
    echo
    echo -e "${YELLOW}$(t node_xhttp_profile_host) ${BOLD_GREEN}$SELF_STEAL_DOMAIN${NC}"
    if [ -n "$public_key" ]; then
        echo -e "${YELLOW}$(t node_xhttp_profile_pbk) ${BOLD_GREEN}$public_key${NC}"
    fi
    echo -e "${YELLOW}$(t node_xhttp_profile_sid) ${BOLD_GREEN}$short_id${NC}"
    echo -e "${YELLOW}$(t node_xhttp_profile_path) ${BOLD_GREEN}$XHTTP_PATH${NC}"
    echo
}

# Print the inbound and host settings for a VLESS XHTTP Direct (Nginx TLS) node
show_node_xhttp_nginx_inbound() {
    echo -e "${BOLD_GREEN}$(t node_xhttp_nginx_profile_title)${NC}"
    echo -e "${YELLOW}$(t node_xhttp_nginx_profile_hint)${NC}"
    echo
    cat <<EOF
{
  "tag": "VLESS-XHTTP-DIRECT",
  "listen": "/dev/shm/xray-xhttp.sock,0666",
  "port": 0,
  "protocol": "vless",
  "settings": {
    "clients": [],
    "decryption": "none"
  },
  "streamSettings": {
    "network": "xhttp",
    "security": "none",
    "xhttpSettings": {
      "host": "$SELF_STEAL_DOMAIN",
      "path": "$XHTTP_PATH",
      "mode": "stream-one",
      "xPaddingBytes": "100-1000",
      "noGRPCHeader": true,
      "noSSEHeader": true,
      "sessionIDPlacement": "path",
      "sessionIDTable": "Base62",
      "sessionIDLength": "16-32",
      "h2Params": {
        "MaxConcurrentStreams": 128,
        "MaxReceiveBufferPerConnection": 2097152,
        "MaxReceiveBufferPerStream": 1048576,
        "MaxReadFrameSize": 65536
      }
    },
    "sockopt": {
      "trustedXForwardedFor": [
        "X-Real-IP"
      ]
    }
  },
  "sniffing": {
    "enabled": true,
    "destOverride": [
      "http",
      "tls",
      "quic"
    ],
    "routeOnly": true
  }
}
EOF
    echo
    echo -e "${YELLOW}$(t node_xhttp_nginx_tcp_note)${NC}"
    echo
    echo -e "${BOLD_GREEN}$(t node_xhttp_nginx_policy_title)${NC}"
    cat <<'EOF'
"policy": {
  "levels": {
    "0": {
      "handshake": 4,
      "connIdle": 180,
      "uplinkOnly": 1,
      "downlinkOnly": 3,
      "bufferSize": 128
    }
  }
}
EOF
    echo
    echo -e "${BOLD_GREEN}$(t node_xhttp_nginx_host_title)${NC}"
    echo -e "${YELLOW}$(t node_xhttp_nginx_host_security_warn)${NC}"
    echo -e "  ${YELLOW}address / sni / host:${NC} ${BOLD_GREEN}$SELF_STEAL_DOMAIN${NC}"
    echo -e "  ${YELLOW}port:${NC}                 ${BOLD_GREEN}443${NC}"
    echo -e "  ${YELLOW}path:${NC}                 ${BOLD_GREEN}$XHTTP_PATH${NC}"
    echo -e "  ${YELLOW}securityLayer:${NC}        ${BOLD_GREEN}TLS${NC}"
    echo -e "  ${YELLOW}alpn:${NC}                 ${BOLD_GREEN}h2${NC}"
    echo -e "  ${YELLOW}fingerprint:${NC}          ${BOLD_GREEN}chrome${NC}"
    echo
    echo -e "${BOLD_GREEN}$(t node_xhttp_nginx_extra_title)${NC}"
    cat <<'EOF'
{
  "mode": "stream-one",
  "xPaddingBytes": "100-1000",
  "noGRPCHeader": true,
  "noSSEHeader": true,
  "sessionIDPlacement": "path",
  "sessionIDTable": "Base62",
  "sessionIDLength": "16-32",
  "headers": {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/136.0.0.0 Safari/537.36"
  },
  "xmux": {
    "maxConcurrency": "8-16",
    "cMaxReuseTimes": 0,
    "hMaxRequestTimes": "150-350",
    "hMaxReusableSecs": "300-600",
    "hKeepAlivePeriod": 20
  }
}
EOF
    echo
}

setup_node() {
    clear

    # Preparation for node-only installation
    if ! prepare_node_installation; then
        return 1
    fi

    select_node_vless_mode

    if [ "$NODE_VLESS_MODE" != "reality-traefik" ]; then
        collect_node_selfsteal_domain
    fi

    collect_panel_ip

    allow_ufw_node_port_from_panel_ip

    check_node_ports

    if [ "$NODE_VLESS_MODE" != "xhttp-nginx" ] && [ "$NODE_VLESS_MODE" != "reality-traefik" ]; then
        select_web_server
    fi

    collect_node_ssl_certificate

    if [ "$NODE_VLESS_MODE" = "xhttp-nginx" ]; then
        prompt_apply_xhttp_sysctl
    fi

    # Create node docker-compose
    create_node_docker_compose "$CERTIFICATE" "$NODE_VLESS_MODE"

    setup_node_log_rotation

    # Setup and start the web server (in selfsteal.sh); it creates the certificate volume first
    setup_selfsteal "$NODE_VLESS_MODE"

    # Start node (waits for the web server)
    start_node_and_show_results

    if [ "$NODE_VLESS_MODE" = "reality" ]; then
        show_node_reality_inbound
    elif [ "$NODE_VLESS_MODE" = "reality-traefik" ]; then
        show_node_reality_traefik_inbound
    elif [ "$NODE_VLESS_MODE" = "tls" ]; then
        show_node_tls_inbound
    elif [ "$NODE_VLESS_MODE" = "xhttp" ]; then
        show_node_xhttp_inbound
    elif [ "$NODE_VLESS_MODE" = "xhttp-nginx" ]; then
        show_node_xhttp_nginx_inbound
    fi

    unset CERTIFICATE
    unset NODE_PORT
    unset SELF_STEAL_DOMAIN
    unset NODE_VLESS_MODE
    unset XHTTP_PATH
    unset REALITY_SPIDER_X
    unset WEB_SERVER
    unset NGINX_HTTPS_READY

    echo -e "\n${BOLD_GREEN}$(t node_press_enter_return)${NC}"
    read -r
}
