#!/bin/bash

# ===================================================================================
#                        XHTTP KERNEL SYSCTL TUNING
# ===================================================================================

apply_xhttp_sysctl() {
    load_bbr_module

    mkdir -p /etc/sysctl.d

    sed 's/^    //' >/etc/sysctl.d/99-xhttp-sysctl.conf <<'EOF'
    # ==============================================================================
    # Kernel sysctl tuning for direct XHTTP/HTTP/2 (RF -> EU)
    # ==============================================================================

    # BBR + fq
    net.core.default_qdisc = fq
    net.ipv4.tcp_congestion_control = bbr

    # Extended socket buffers for high BDP (1 Gbps x 40-80 ms ~ 5-10 MB)
    net.core.rmem_max = 16777216
    net.core.wmem_max = 16777216
    net.core.rmem_default = 262144
    net.core.wmem_default = 262144
    net.ipv4.tcp_rmem = 4096 131072 16777216
    net.ipv4.tcp_wmem = 4096 65536 16777216

    # Do not reset cwnd after idle pause between HTTP/2 frames
    net.ipv4.tcp_slow_start_after_idle = 0

    # Minimize bufferbloat and latency in HTTP/2 multiplexing (128 KB)
    net.ipv4.tcp_notsent_lowat = 131072

    # Automatic MTU blackhole probing (helps with large X25519MLKEM768 ClientHello)
    net.ipv4.tcp_mtu_probing = 1

    # Queue headroom for bursts of concurrent connections
    net.core.somaxconn = 8192
    net.core.netdev_max_backlog = 16384
    net.ipv4.tcp_max_syn_backlog = 8192
    net.ipv4.tcp_fin_timeout = 15
    net.ipv4.tcp_tw_reuse = 1

    # TCP keepalive to drop dead mobile clients
    net.ipv4.tcp_keepalive_time = 60
    net.ipv4.tcp_keepalive_intvl = 15
    net.ipv4.tcp_keepalive_probes = 4
EOF

    if sysctl --system >/dev/null 2>&1; then
        apply_qdisc_now
        show_success "$(t xhttp_sysctl_applied)"
    else
        sysctl -p /etc/sysctl.d/99-xhttp-sysctl.conf >/dev/null 2>&1 || true
        apply_qdisc_now
        show_warning "$(t xhttp_sysctl_partial)"
    fi
}

prompt_apply_xhttp_sysctl() {
    if prompt_yes_no "$(t xhttp_sysctl_prompt)" "$ORANGE"; then
        apply_xhttp_sysctl
    else
        show_info "$(t xhttp_sysctl_skipped)"
    fi
}
