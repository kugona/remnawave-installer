#!/bin/bash

# ===================================================================================
#                           REALITY FALLBACK SITE DEPLOYMENT
# ===================================================================================

# Returns 0 if the target site directory is empty or only holds the old Welcome stub
is_stock_placeholder_site() {
    local dir="$1"
    local index="$dir/index.html"

    if [ ! -f "$index" ]; then
        return 0
    fi

    local size
    size=$(wc -c <"$index" 2>/dev/null || echo 0)
    if [ "$size" -lt 400 ] && grep -q '<h1>Welcome</h1>' "$index" 2>/dev/null; then
        return 0
    fi

    return 1
}

# Write a clean minimal HTML fallback only if network download failed and no index exists
write_minimal_fallback_index() {
    local dir="$1"

    cat >"$dir/index.html" <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Akami Converter — Media &amp; File Studio</title>
</head>
<body>
    <main>
        <h1>Akami Converter</h1>
        <p>Service online.</p>
    </main>
</body>
</html>
EOF
    chmod 644 "$dir/index.html"
}

# Install the Akami Converter static fallback site from the repository into target_dir.
# Usage: install_fallback_site [target_dir] [force=false]
install_fallback_site() {
    local target_dir="${1:-$FALLBACK_SITE_DIR}"
    local force="${2:-false}"

    mkdir -p "$target_dir"
    chmod 755 "$target_dir"

    if [ "$force" != "true" ] && ! is_stock_placeholder_site "$target_dir"; then
        show_info "$(t fallback_site_kept) $target_dir"
        return 0
    fi

    local base_url="$INSTALLER_REPO/$INSTALLER_BRANCH/site"
    local tmp_dir
    tmp_dir=$(mktemp -d /tmp/remnawave-site-XXXXXX)
    local all_ok=true
    local file

    show_info "$(t fallback_site_installing)" "$ORANGE"

    for file in "${FALLBACK_SITE_FILES[@]}"; do
        if ! curl -fsSL --retry 2 --connect-timeout 10 --max-time 30 "$base_url/$file" -o "$tmp_dir/$file" 2>/dev/null; then
            all_ok=false
            break
        fi
    done

    if [ "$all_ok" = "true" ] && [ -s "$tmp_dir/index.html" ]; then
        for file in "${FALLBACK_SITE_FILES[@]}"; do
            mv -f "$tmp_dir/$file" "$target_dir/$file"
            chmod 644 "$target_dir/$file"
            if command -v gzip >/dev/null 2>&1; then
                gzip -9 -kf "$target_dir/$file" 2>/dev/null || true
                [ -f "$target_dir/$file.gz" ] && chmod 644 "$target_dir/$file.gz"
            fi
        done
        rm -rf "$tmp_dir"
        show_success "$(t fallback_site_installed) $target_dir"
        return 0
    fi

    rm -rf "$tmp_dir"
    show_warning "$(t fallback_site_download_failed)"
    if [ ! -f "$target_dir/index.html" ]; then
        write_minimal_fallback_index "$target_dir"
    fi
    return 1
}
