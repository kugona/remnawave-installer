#!/bin/bash

# ===================================================================================
#                                TRAEFIK CONFIGURATION
# ===================================================================================

# Layout of a Traefik selfsteal directory (/opt/remnanode/selfsteal):
#   traefik.yml         - static config (127.0.0.1:9443 entrypoint, file provider)
#   dynamic.yml         - TLS router on spiderX path returning 401 (enables TLS 1.3
#                         + HTTP/2 with TRAEFIK DEFAULT CERT on the entrypoint)
#   docker-compose.yml

write_traefik_config() {
    local dir="$1"
    local spider_x="${2:-/$(openssl rand -hex 8)}"

    mkdir -p "$dir"

    cat >"$dir/traefik.yml" <<EOF
global:
  checkNewVersion: false
  sendAnonymousUsage: false

api:
  dashboard: false
  insecure: false

entryPoints:
  websecure:
    address: "127.0.0.1:$SELFSTEAL_PORT"

providers:
  file:
    filename: "/etc/traefik/dynamic.yml"
    watch: true

log:
  level: WARN
EOF

    local auth_user auth_pass auth_hash
    auth_user="u$(openssl rand -hex 4)"
    auth_pass=$(openssl rand -hex 16)
    auth_hash=$(printf '%s\n' "$auth_pass" | openssl passwd -apr1 -stdin)

    cat >"$dir/dynamic.yml" <<EOF
http:
  routers:
    spiderx-router:
      entryPoints:
        - websecure
      rule: "Path(\`${spider_x}\`)"
      middlewares:
        - spiderx-auth
      service: noop@internal
      tls: {}

  middlewares:
    spiderx-auth:
      basicAuth:
        realm: "Restricted"
        users:
          - "${auth_user}:${auth_hash}"

tls:
  options:
    default:
      minVersion: VersionTLS12
      alpnProtocols:
        - h2
        - http/1.1
EOF
}

write_traefik_docker_compose() {
    local dir="$1"
    local container="$2"

    cat >"$dir/docker-compose.yml" <<EOF
services:
    traefik:
        image: $TRAEFIK_IMAGE
        container_name: $container
        hostname: $container
        restart: unless-stopped
        volumes:
            - ./traefik.yml:/etc/traefik/traefik.yml:ro
            - ./dynamic.yml:/etc/traefik/dynamic.yml:ro
        network_mode: host
        healthcheck:
            test: ["CMD", "nc", "-z", "127.0.0.1", "$SELFSTEAL_PORT"]
            interval: 2s
            timeout: 5s
            retries: 15
            start_period: 5s
        logging:
            driver: 'json-file'
            options:
                max-size: '100m'
                max-file: '5'
EOF

    create_makefile "$dir"
}

# Setting up Traefik for domainless REALITY: listens on 127.0.0.1:$SELFSTEAL_PORT
# with TRAEFIK DEFAULT CERT (TLS 1.3 + HTTP/2), returning 401 on spiderX and 404 elsewhere.
setup_traefik_selfsteal() {
    write_traefik_config "$SELFSTEAL_DIR" "$REALITY_SPIDER_X"
    write_traefik_docker_compose "$SELFSTEAL_DIR" "traefik-selfsteal"

    if ! start_container "$SELFSTEAL_DIR" "Traefik"; then
        show_error "$(t selfsteal_installation_stopped)"
        exit 1
    fi

    WEB_SERVER_STATUS=$(docker compose -f "$SELFSTEAL_DIR/docker-compose.yml" ps --services --filter "status=running" | grep -q "traefik" && echo "running" || echo "stopped")

    if [ "$WEB_SERVER_STATUS" = "running" ]; then
        echo -e "${LIGHT_GREEN}$(t traefik_cert_info) ${BOLD_GREEN}TRAEFIK DEFAULT CERT (127.0.0.1:$SELFSTEAL_PORT)${NC}"
        echo -e "${LIGHT_GREEN}$(t selfsteal_directory_info) ${BOLD_GREEN}$SELFSTEAL_DIR${NC}"
        echo
    fi
}
