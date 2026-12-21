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
    # Priorities: stability under DPI, low RAM, fast client download delivery
    # ==============================================================================

    # BBR + fq pacing
    net.core.default_qdisc = fq
    net.ipv4.tcp_congestion_control = bbr

    # RAM-efficient socket buffers scaling up to 8 MB (covers >1.2 Gbps @ 50 ms RTT)
    net.core.rmem_max = 8388608
    net.core.wmem_max = 8388608
    net.core.rmem_default = 65536
    net.core.wmem_default = 65536
    net.ipv4.tcp_rmem = 4096 87380 8388608
    net.ipv4.tcp_wmem = 4096 32768 8388608
    net.ipv4.tcp_moderate_rcvbuf = 1

    # Do not reset cwnd after idle pause between HTTP/2 frames
    net.ipv4.tcp_slow_start_after_idle = 0

    # Minimize bufferbloat and kernel write-queue RAM in HTTP/2 multiplexing (64 KB)
    net.ipv4.tcp_notsent_lowat = 65536

    # Automatic MTU blackhole probing (helps with large X25519MLKEM768 ClientHello)
    net.ipv4.tcp_mtu_probing = 1

    # Disable TCP Fast Open (some ISPs/DPI drop SYN packets carrying data)
    net.ipv4.tcp_fastopen = 0

    # SYN flood protection and bounded queue footprints
    net.ipv4.tcp_syncookies = 1
    net.core.somaxconn = 4096
    net.core.netdev_max_backlog = 4096
    net.ipv4.tcp_max_syn_backlog = 4096

    # Fast cleanup of orphaned/blackholed TCP sockets (stability + RAM)
    net.ipv4.tcp_fin_timeout = 15
    net.ipv4.tcp_tw_reuse = 1
    net.ipv4.tcp_max_orphans = 8192
    net.ipv4.tcp_orphan_retries = 2
    net.ipv4.tcp_retries2 = 8

    # Aggressive TCP keepalive to drop dead mobile/CGNAT clients (~75s)
    net.ipv4.tcp_keepalive_time = 45
    net.ipv4.tcp_keepalive_intvl = 10
    net.ipv4.tcp_keepalive_probes = 3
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
