#!/bin/bash

# Remnawave Installer 

# Including module: constants.sh

LANG_CODE="${LANG_CODE:-en}"
REMNAWAVE_BRANCH="${REMNAWAVE_BRANCH:-main}"
INSTALLER_BRANCH="${INSTALLER_BRANCH:-main}"
KEEP_WEB_SERVER_DATA="${KEEP_WEB_SERVER_DATA:-${KEEP_ANGIE_DATA:-false}}"

while [[ $# -gt 0 ]]; do
    case $1 in
        --lang=*)
            LANG_CODE="${1#*=}"
            shift
            ;;
        --lang)
            LANG_CODE="$2"
            shift 2
            ;;
        --panel-branch=*)
            REMNAWAVE_BRANCH="${1#*=}"
            shift
            ;;
        --panel-branch)
            REMNAWAVE_BRANCH="$2"
            shift 2
            ;;
        --installer-branch=*)
            INSTALLER_BRANCH="${1#*=}"
            shift
            ;;
        --installer-branch)
            INSTALLER_BRANCH="$2"
            shift 2
            ;;
        --keep-angie-data|--keep-caddy-data|--keep-nginx-data)
            KEEP_WEB_SERVER_DATA="true"
            shift
            ;;
        *)
            shift
            ;;
    esac
done

BOLD_BLUE=$(tput setaf 4)
BOLD_GREEN=$(tput setaf 2)
BOLD_YELLOW=$(tput setaf 11)
LIGHT_GREEN=$(tput setaf 10)
BOLD_BLUE_MENU=$(tput setaf 6)
ORANGE=$(tput setaf 3)
BOLD_RED=$(tput setaf 1)
BLUE=$(tput setaf 6)
GREEN=$(tput setaf 2)
YELLOW=$(tput setaf 3)
NC=$(tput sgr0)

VERSION="2.4.0"

PINNED_BACKEND_TAG="3.4.3"
PINNED_NODE_TAG="3.4.1"
PINNED_SUBPAGE_TAG="8.0.0"
LEGACY_NODE_TAG="2.8.0"
LEGACY_SUBPAGE_TAG="7.2.6"

if [[ "$REMNAWAVE_BRANCH" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
    # Use the version number as tag directly
    REMNAWAVE_BACKEND_TAG="$REMNAWAVE_BRANCH"
    # Node and subscription page are versioned independently of the panel
    if [[ "$REMNAWAVE_BRANCH" =~ ^2\. ]]; then
        REMNAWAVE_NODE_TAG="$LEGACY_NODE_TAG"
        REMNAWAVE_SUBPAGE_TAG="$LEGACY_SUBPAGE_TAG"
    else
        REMNAWAVE_NODE_TAG="$PINNED_NODE_TAG"
        REMNAWAVE_SUBPAGE_TAG="$PINNED_SUBPAGE_TAG"
    fi
elif [ "$REMNAWAVE_BRANCH" = "dev" ]; then
    REMNAWAVE_BACKEND_TAG="dev"
    REMNAWAVE_NODE_TAG="dev"
    REMNAWAVE_SUBPAGE_TAG="dev"
elif [ "$REMNAWAVE_BRANCH" = "alpha" ]; then
    REMNAWAVE_BACKEND_TAG="alpha"
    REMNAWAVE_NODE_TAG="dev"  # Node doesn't have alpha tag, use dev
    REMNAWAVE_SUBPAGE_TAG="dev"
else
    # Stable versions for main
    REMNAWAVE_BACKEND_TAG="$PINNED_BACKEND_TAG"
    REMNAWAVE_NODE_TAG="$PINNED_NODE_TAG"
    REMNAWAVE_SUBPAGE_TAG="$PINNED_SUBPAGE_TAG"
fi

if [[ "$REMNAWAVE_BACKEND_TAG" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
    REMNAWAVE_BACKEND_ENV_REF="refs/tags/$REMNAWAVE_BACKEND_TAG"
elif [ "$REMNAWAVE_BRANCH" = "alpha" ]; then
    REMNAWAVE_BACKEND_ENV_REF="refs/heads/dev"
else
    REMNAWAVE_BACKEND_ENV_REF="refs/heads/$REMNAWAVE_BRANCH"
fi

REMNAWAVE_BACKEND_RAW="https://raw.githubusercontent.com/remnawave/backend"
REMNAWAVE_ENV_SAMPLE_URL="$REMNAWAVE_BACKEND_RAW/$REMNAWAVE_BACKEND_ENV_REF/.env.sample"
INSTALLER_REPO="https://raw.githubusercontent.com/kugona/remnawave-installer/refs/heads"

REMNAWAVE_DIR="/opt/remnawave"
REMNANODE_DIR="/opt/remnanode"
SUBSCRIPTION_PAGE_DIR="$REMNAWAVE_DIR/subscription"
LEGACY_SUBSCRIPTION_PAGE_DIR="$REMNAWAVE_DIR/subscription-page"

ANGIE_IMAGE="docker.angie.software/angie:1.12.4-alpine"
ACME_DIRECTORY_URL="https://acme-v02.api.letsencrypt.org/directory"
ANGIE_ACME_VOLUME="remnawave-angie-acme"
ANGIE_ACME_DIR="/var/lib/angie/acme"
SELFSTEAL_PORT="9443"

CADDY_IMAGE="caddy:2.11.4"
CADDY_DATA_VOLUME="remnawave-caddy-ssl-data"
CADDY_CERT_DIR="/data/caddy/certificates/acme-v02.api.letsencrypt.org-directory"
CADDY_NODE_DATA_DIR="/var/lib/caddy"
CADDY_CERT_PORT="9444"

NGINX_IMAGE="nginx:stable-trixie"
FALLBACK_SITE_DIR="/var/www/site"
FALLBACK_SITE_FILES=("index.html" "styles.css" "app.js" "encoders.js" "favicon.svg" "robots.txt" "site.webmanifest")
NGINX_SITE_DIR="$FALLBACK_SITE_DIR"
NGINX_CERTBOT_DIR="/var/www/certbot"

TRAEFIK_IMAGE="traefik:v3"

SELFSTEAL_DIR="/opt/remnanode/selfsteal"
LOCAL_REMNANODE_DIR="$REMNAWAVE_DIR/node"

# Including module: i18n.sh


declare -A TRANSLATIONS_EN
declare -A TRANSLATIONS_RU

t() {
    local key="$1"
    local value=""

    # Get the value from the appropriate language array
    case "$LANG_CODE" in
        "ru")
            value="${TRANSLATIONS_RU[$key]:-}"
            ;;
        "en"|*)
            value="${TRANSLATIONS_EN[$key]:-}"
            ;;
    esac

    # Return the translation or show missing key
    if [ -n "$value" ]; then
        echo "$value"
    else
        echo "[$key]" # Show key if no translation found
    fi
}

# Including module: en.sh



TRANSLATIONS_EN[error_root_required]="Error: This script must be run as root (sudo)"
TRANSLATIONS_EN[error_invalid_choice]="Invalid choice, please try again."
TRANSLATIONS_EN[error_empty_response]="Error: Empty response from server when creating user."
TRANSLATIONS_EN[error_failed_create_user]="Error: Failed to create user. HTTP status:"
TRANSLATIONS_EN[error_passwords_no_match]="Passwords do not match. Please try again."
TRANSLATIONS_EN[error_enter_yn]="Please enter 'y' or 'n'."
TRANSLATIONS_EN[error_enter_number_between]="Please enter a number between"

TRANSLATIONS_EN[main_menu_title]="Remnawave Panel Installer by uphantom v"
TRANSLATIONS_EN[main_menu_script_branch]="Script branch:"
TRANSLATIONS_EN[main_menu_panel_branch]="Panel branch:"
TRANSLATIONS_EN[main_menu_install_components]="Install Panel/Node"
TRANSLATIONS_EN[main_menu_update_components]="Update Panel/Node"
TRANSLATIONS_EN[main_menu_restart_panel]="Restart panel"
TRANSLATIONS_EN[main_menu_remove_panel]="Remove panel"
TRANSLATIONS_EN[main_menu_rescue_cli]="Remnawave Rescue CLI [Reset admin]"
TRANSLATIONS_EN[main_menu_show_credentials]="Show panel access credentials"
TRANSLATIONS_EN[main_menu_warp_integration]="Add WARP integration (Native WARP in Docker)"
TRANSLATIONS_EN[main_menu_exit]="Exit"
TRANSLATIONS_EN[main_menu_select_option]="Select option:"

TRANSLATIONS_EN[install_menu_title]="Install Panel/Node"
TRANSLATIONS_EN[install_menu_panel_only]="Panel Only:"
TRANSLATIONS_EN[install_menu_panel_full_security]="Panel with Basic Auth, 401 without credentials (recommended)"
TRANSLATIONS_EN[install_menu_panel_simple_security]="Panel with a secret link, 403 without the link"
TRANSLATIONS_EN[install_menu_node_only]="Node Only:"
TRANSLATIONS_EN[install_menu_node_separate]="Node only (for separate server)"
TRANSLATIONS_EN[install_menu_all_in_one]="All-in-One:"
TRANSLATIONS_EN[install_menu_panel_node_full]="Panel + Node with Basic Auth, 401 without credentials"
TRANSLATIONS_EN[install_menu_panel_node_simple]="Panel + Node with a secret link, 403 without the link"
TRANSLATIONS_EN[install_menu_back]="Back to main menu"

TRANSLATIONS_EN[update_menu_title]="Update Panel/Node"
TRANSLATIONS_EN[update_menu_panel_only]="Panel Only:"
TRANSLATIONS_EN[update_menu_panel_update]="Update Panel (also updates node if on the same server)"
TRANSLATIONS_EN[update_menu_node_only]="Node Only:"
TRANSLATIONS_EN[update_menu_node_separate]="Update Node (separate server or All-in-One)"
TRANSLATIONS_EN[update_menu_back]="Back to main menu"

TRANSLATIONS_EN[prompt_yes_no_suffix]=" (y/n): "
TRANSLATIONS_EN[prompt_yes_no_default_suffix]=" (y/n) ["
TRANSLATIONS_EN[prompt_enter_to_continue]="Press Enter to continue..."
TRANSLATIONS_EN[prompt_enter_to_return]="Press Enter to return to menu..."

TRANSLATIONS_EN[success_bbr_enabled]="BBR successfully enabled"
TRANSLATIONS_EN[success_bbr_disabled]="BBR disabled, active cubic + fq_codel"
TRANSLATIONS_EN[success_credentials_saved]="Credentials saved in file:"
TRANSLATIONS_EN[success_installation_complete]="Installation complete. Press Enter to continue..."

TRANSLATIONS_EN[warning_telegram_token_empty]="Bot token is empty — Telegram notifications will be disabled."
TRANSLATIONS_EN[warning_bbr_not_configured]="BBR was not configured in /etc/sysctl.conf"
TRANSLATIONS_EN[warning_enter_different_domain]="Please enter a different domain for"

TRANSLATIONS_EN[info_removing_bbr_config]="Removing BBR configuration from /etc/sysctl.conf…"
TRANSLATIONS_EN[info_installation_directory]="Installation directory:"

TRANSLATIONS_EN[bbr_enable]="Enable BBR"
TRANSLATIONS_EN[bbr_disable]="Disable BBR"

TRANSLATIONS_EN[telegram_bot_token]="Enter your Telegram bot token (press Enter to skip notifications): "
TRANSLATIONS_EN[telegram_nodes_chat_id]="Enter the chat ID for node event notifications: "
TRANSLATIONS_EN[telegram_enable_user_notifications]="Do you want to enable notifications about user events?"
TRANSLATIONS_EN[telegram_users_chat_id]="Enter the chat ID for user event notifications: "
TRANSLATIONS_EN[telegram_enable_crm_notifications]="Do you want to enable CRM notifications?"
TRANSLATIONS_EN[telegram_crm_chat_id]="Enter the chat ID for CRM notifications: "
TRANSLATIONS_EN[telegram_enable_service_notifications]="Do you want to enable service notifications?"
TRANSLATIONS_EN[telegram_service_chat_id]="Enter the chat ID for service notifications: "
TRANSLATIONS_EN[telegram_enable_tblocker_notifications]="Do you want to enable Torrent Blocker notifications? (the tblocker service itself is installed on nodes separately)"
TRANSLATIONS_EN[telegram_tblocker_chat_id]="Enter the chat ID for Torrent Blocker notifications: "
TRANSLATIONS_EN[telegram_thread_id]="Enter the thread ID (leave empty to skip): "
TRANSLATIONS_EN[telegram_use_topics]="Do you want to use Telegram topics?"

TRANSLATIONS_EN[domain_panel_prompt]="Enter Panel domain (will be used on panel server), e.g. panel.example.com"
TRANSLATIONS_EN[domain_subscription_prompt]="Enter Subscription domain (will be used on panel server), e.g. sub.example.com"
TRANSLATIONS_EN[domain_selfsteal_prompt]="Enter Selfsteal domain (will be used on node server), e.g. domain.example.com"

TRANSLATIONS_EN[auth_admin_username]="Enter admin username: "
TRANSLATIONS_EN[auth_admin_password]="Enter admin password: "
TRANSLATIONS_EN[auth_confirm_password]="Please confirm your password"

TRANSLATIONS_EN[panel_invalid_auth_type]="Invalid authentication type"
TRANSLATIONS_EN[panel_auth_type_options]="Valid options: 'cookie' or 'full'"

TRANSLATIONS_EN[results_secure_login_link]="Secure login link (with secret key):"
TRANSLATIONS_EN[results_user_subscription_url]="User subscription URL:"
TRANSLATIONS_EN[results_admin_login]="Admin login:"
TRANSLATIONS_EN[results_admin_password]="Admin password:"
TRANSLATIONS_EN[results_basic_auth_login]="Basic Auth login:"
TRANSLATIONS_EN[results_basic_auth_password]="Basic Auth password:"
TRANSLATIONS_EN[results_remnawave_admin_login]="Remnawave admin login:"
TRANSLATIONS_EN[results_remnawave_admin_password]="Remnawave admin password:"
TRANSLATIONS_EN[results_panel_url]="Panel URL:"

TRANSLATIONS_EN[qr_subscription_url]="Subscription URL QR Code"

TRANSLATIONS_EN[password_min_length]="Password must contain at least"
TRANSLATIONS_EN[password_min_length_suffix]="characters."
TRANSLATIONS_EN[password_need_digit]="Password must contain at least one digit."
TRANSLATIONS_EN[password_need_lowercase]="Password must contain at least one lowercase letter."
TRANSLATIONS_EN[password_need_uppercase]="Password must contain at least one uppercase letter."
TRANSLATIONS_EN[password_try_again]="Please try again."

TRANSLATIONS_EN[port_panel_prompt]="Enter Panel port (default: 443): "
TRANSLATIONS_EN[port_node_prompt]="Enter Node port (default: 2222): "

TRANSLATIONS_EN[installation_preparing]="Preparing installation..."
TRANSLATIONS_EN[installation_starting_services]="Starting services..."
TRANSLATIONS_EN[installation_configuring]="Configuring..."

TRANSLATIONS_EN[credentials_found]="Panel access credentials found:"
TRANSLATIONS_EN[credentials_not_found]="Credentials file not found!"
TRANSLATIONS_EN[credentials_file_location]="The credentials file does not exist at:"
TRANSLATIONS_EN[credentials_reasons]="This usually means:"
TRANSLATIONS_EN[credentials_reason_not_installed]="Panel is not installed yet"
TRANSLATIONS_EN[credentials_reason_incomplete]="Installation was not completed successfully"
TRANSLATIONS_EN[credentials_reason_deleted]="Credentials file was manually deleted"
TRANSLATIONS_EN[credentials_try_install]="Try installing the panel first using option 1 from the main menu."

TRANSLATIONS_EN[cli_container_not_running]="Remnawave container is not running!"
TRANSLATIONS_EN[cli_ensure_panel_running]="Please make sure the panel is installed and running."
TRANSLATIONS_EN[cli_session_completed]="CLI session completed successfully"
TRANSLATIONS_EN[cli_session_failed]="CLI session failed or was interrupted"

TRANSLATIONS_EN[removal_installation_detected]="RemnaWave installation detected."
TRANSLATIONS_EN[removal_confirm_delete]="Are you sure you want to completely DELETE Remnawave? IT WILL REMOVE ALL DATA!!! Continue?"
TRANSLATIONS_EN[removal_previous_detected]="Previous RemnaWave installation detected."
TRANSLATIONS_EN[removal_confirm_continue]="To continue, you need to DELETE previous Remnawave installation. IT WILL REMOVE ALL DATA!!! Continue?"
TRANSLATIONS_EN[removal_complete_success]="Remnawave has been completely removed from your system. Press any key to continue..."
TRANSLATIONS_EN[removal_previous_success]="Previous installation removed."
TRANSLATIONS_EN[removal_no_installation]="No Remnawave installation detected on this system."
TRANSLATIONS_EN[removal_keep_web_server_data]="✓ Web server data (certificates) will be preserved."

TRANSLATIONS_EN[restart_panel_dir_not_found]="Error: panel directory not found at /opt/remnawave!"
TRANSLATIONS_EN[restart_install_panel_first]="Please install Remnawave panel first."
TRANSLATIONS_EN[restart_compose_not_found]="Error: docker-compose.yml not found in panel directory!"
TRANSLATIONS_EN[restart_installation_corrupted]="Panel installation may be corrupted or incomplete."
TRANSLATIONS_EN[restart_starting_panel]="Starting main panel..."
TRANSLATIONS_EN[restart_starting_subscription]="Starting subscription page..."
TRANSLATIONS_EN[restart_success]="Panel restarted successfully"

TRANSLATIONS_EN[main_menu_view_logs]="View logs"
TRANSLATIONS_EN[logs_dir_not_found]="Error: installation directory not found! Neither /opt/remnawave nor /opt/remnanode exists."
TRANSLATIONS_EN[logs_container_not_running]="Error: no containers are running!"
TRANSLATIONS_EN[logs_viewing]="Viewing container logs..."
TRANSLATIONS_EN[logs_exit_hint]="Press Ctrl+C to exit"
TRANSLATIONS_EN[logs_select_component]="Select component to view logs:"
TRANSLATIONS_EN[logs_option_panel]="Panel (backend, database, redis)"
TRANSLATIONS_EN[logs_option_node]="Node"
TRANSLATIONS_EN[logs_option_back]="Back"

TRANSLATIONS_EN[update_panel_dir_not_found]="Error: panel directory not found at /opt/remnawave!"
TRANSLATIONS_EN[update_node_dir_not_found]="Error: node directory not found at /opt/remnanode!"
TRANSLATIONS_EN[update_install_first]="Please install components first."
TRANSLATIONS_EN[update_compose_not_found]="Error: docker-compose.yml not found!"
TRANSLATIONS_EN[update_installation_corrupted]="Installation may be corrupted or incomplete."
TRANSLATIONS_EN[update_warning_title]="⚠️  IMPORTANT: Before updating"
TRANSLATIONS_EN[update_warning_backup]="• Make sure you have backups of your data"
TRANSLATIONS_EN[update_warning_changelog]="• Read the changelog before updating:"
TRANSLATIONS_EN[update_warning_panel_releases]="  Panel: https://github.com/remnawave/backend/releases/"
TRANSLATIONS_EN[update_warning_node_releases]="  Node: https://github.com/remnawave/node/releases/"
TRANSLATIONS_EN[update_warning_downtime]="• Update process will cause temporary service downtime"
TRANSLATIONS_EN[update_warning_confirm]="Do you want to continue with the update?"
TRANSLATIONS_EN[update_checking_images]="Checking for image updates..."
TRANSLATIONS_EN[update_pulling_images]="Pulling latest images..."
TRANSLATIONS_EN[update_no_updates_available]="No updates available - all images are already up to date"
TRANSLATIONS_EN[update_images_updated]="New images downloaded, proceeding with restart..."
TRANSLATIONS_EN[update_pull_failed]="Failed to pull images"
TRANSLATIONS_EN[update_stopping_services]="Stopping services..."
TRANSLATIONS_EN[update_starting_services]="Starting updated services..."
TRANSLATIONS_EN[update_panel_success]="Panel updated successfully"
TRANSLATIONS_EN[update_node_success]="Node updated successfully"
TRANSLATIONS_EN[update_all_success]="Panel and Node updated successfully"
TRANSLATIONS_EN[update_no_restart_needed]="No restart needed - services are already running the latest versions"
TRANSLATIONS_EN[update_cleaning_images]="Cleaning unused images..."
TRANSLATIONS_EN[update_cleanup_complete]="Cleanup completed"
TRANSLATIONS_EN[update_cancelled]="Update cancelled by user"
TRANSLATIONS_EN[update_recreate_panel_failed]="Failed to recreate panel services"
TRANSLATIONS_EN[update_recreate_subscription_failed]="Failed to recreate subscription page services"
TRANSLATIONS_EN[update_recreate_node_failed]="Failed to recreate node services"
TRANSLATIONS_EN[update_verifying_panel]="Verifying the panel container stays up (may take up to 15 seconds)..."
TRANSLATIONS_EN[update_panel_not_running]="Panel container is not running after the update"
TRANSLATIONS_EN[update_check_logs]="Check the logs: cd /opt/remnawave && docker compose logs -f remnawave"
TRANSLATIONS_EN[update_major_v3_title]="⚠️  A major panel update is available: 2.x → 3.x"
TRANSLATIONS_EN[update_major_v3_details]="• This release contains breaking changes. Back up your database first, then read the changelog:"
TRANSLATIONS_EN[update_major_v3_confirm]="Update the panel to version 3.x?"
TRANSLATIONS_EN[update_node_v3_confirm]="Before upgrading this node to 3.x, update the remote panel to 3.x and check its REALITY profiles. Continue?"
TRANSLATIONS_EN[update_major_v3_skipped]="Staying on panel 2.x, only 2.x updates will be installed"
TRANSLATIONS_EN[update_major_v3_done]="Configuration migrated to 3.x, backup saved to"
TRANSLATIONS_EN[update_major_v3_new_secret]="JWT_AUTH_SECRET not found in .env, a new APP_SECRET was generated. Recreate the subscription page API token if it stops working."
TRANSLATIONS_EN[update_reality_fix_checking]="Checking REALITY configurations..."
TRANSLATIONS_EN[update_reality_fix_title]="⚠️  REALITY profiles have no minClientVer set"
TRANSLATIONS_EN[update_reality_fix_details]="• Recent Xray versions require client version 26.3.27 or newer by default. This sends mihomo, sing-box and older Xray clients to the fallback. Setting minClientVer=0.0.0 removes the restriction."
TRANSLATIONS_EN[update_reality_fix_profiles]="Profiles to update"
TRANSLATIONS_EN[update_reality_fix_confirm]="Add minClientVer=0.0.0 to these profiles?"
TRANSLATIONS_EN[update_reality_fix_skipped]="Profiles left unchanged"
TRANSLATIONS_EN[update_reality_fix_updating]="Updating profile"
TRANSLATIONS_EN[update_reality_fix_done]="Profiles updated"
TRANSLATIONS_EN[update_reality_fix_failed]="Failed to update profile"

TRANSLATIONS_EN[services_starting_containers]="Starting containers..."
TRANSLATIONS_EN[services_installation_stopped]="Installation stopped"

TRANSLATIONS_EN[system_distro_not_supported]="Distribution"
TRANSLATIONS_EN[system_dependencies_success]="All dependencies installed and configured."
TRANSLATIONS_EN[system_created_directory]="Created directory:"
TRANSLATIONS_EN[system_installation_cancelled]="Installation cancelled. Returning to main menu."
TRANSLATIONS_EN[system_distro_not_supported]="Distribution not supported:"
TRANSLATIONS_EN[docker_already_installed]="Modern Docker is already installed and up-to-date:"
TRANSLATIONS_EN[docker_check_failed]="Modern Docker installation not found. Proceeding with a full (re)installation."
TRANSLATIONS_EN[removing_old_docker]="Removing old or conflicting Docker installation..."
TRANSLATIONS_EN[old_docker_removed]="Old Docker installation successfully removed."
TRANSLATIONS_EN[deleting_docker_data]="WARNING: Deleting all existing Docker data (images, containers, volumes)..."
TRANSLATIONS_EN[spinner_updating_apt_cache]="Updating package cache (apt)..."
TRANSLATIONS_EN[spinner_installing_packages]="Installing required packages:"
TRANSLATIONS_EN[packages_already_installed]="Required packages are already installed."
TRANSLATIONS_EN[installing_docker]="Installing Docker Engine..."
TRANSLATIONS_EN[docker_installed]="Docker Engine has been successfully installed."
TRANSLATIONS_EN[apt_cache_update_failed]="Failed to update APT package cache."
TRANSLATIONS_EN[package_install_failed]="Failed to install required packages:"
TRANSLATIONS_EN[docker_gpg_key_download_failed]="Failed to download Docker repository GPG key."
TRANSLATIONS_EN[docker_repo_setup_failed]="Failed to configure Docker APT repository."
TRANSLATIONS_EN[docker_install_failed]="Failed to install Docker Engine packages."
TRANSLATIONS_EN[docker_service_start_failed]="Failed to start Docker service."
TRANSLATIONS_EN[docker_verify_failed]="Docker installation verification failed."
TRANSLATIONS_EN[spinner_starting_docker]="Starting Docker service..."
TRANSLATIONS_EN[spinner_docker_already_running]="Docker service is already running."
TRANSLATIONS_EN[spinner_adding_user_to_group]="Adding current user to the 'docker' group..."
TRANSLATIONS_EN[relogin_required]="You need to log out and log back in for group changes to take effect."
TRANSLATIONS_EN[spinner_firewall_already_set]="Firewall rules are already configured."
TRANSLATIONS_EN[spinner_configuring_firewall]="Configuring firewall (UFW)..."
TRANSLATIONS_EN[ufw_ports_opened]="Firewall configured. Opened TCP ports:"
TRANSLATIONS_EN[spinner_auto_updates_already_set]="Automatic security updates are already enabled."
TRANSLATIONS_EN[spinner_setting_auto_updates]="Enabling automatic security updates..."
TRANSLATIONS_EN[auto_updates_enabled]="Automatic security updates have been enabled."
TRANSLATIONS_EN[all_dependencies_installed]="All dependencies and basic setup are complete."

TRANSLATIONS_EN[prompt_press_any_key]="Press any key to continue..."

TRANSLATIONS_EN[spinner_generating_keys]="Generating x25519 keys..."
TRANSLATIONS_EN[spinner_updating_xray]="Updating Xray configuration..."
TRANSLATIONS_EN[spinner_registering_user]="Registering user"
TRANSLATIONS_EN[spinner_getting_public_key]="Getting public key..."
TRANSLATIONS_EN[spinner_creating_node]="Creating node..."
TRANSLATIONS_EN[spinner_creating_config_profile]="Creating configuration profile..."
TRANSLATIONS_EN[spinner_getting_config_profiles]="Getting configuration profiles..."
TRANSLATIONS_EN[spinner_deleting_config_profile]="Deleting default configuration profile..."
TRANSLATIONS_EN[spinner_getting_squads]="Getting list of squads..."
TRANSLATIONS_EN[spinner_updating_squad]="Updating squad with new inbound..."
TRANSLATIONS_EN[spinner_creating_host]="Creating host..."
TRANSLATIONS_EN[spinner_creating_api_token]="Creating API token for Subscription Page..."
TRANSLATIONS_EN[spinner_cleaning_services]="Cleaning up"
TRANSLATIONS_EN[spinner_force_removing]="Force removing container"
TRANSLATIONS_EN[spinner_removing_directory]="Removing directory"
TRANSLATIONS_EN[spinner_stopping_subscription]="Stopping remnawave-subscription-page container"
TRANSLATIONS_EN[spinner_restarting_panel]="Restarting panel..."
TRANSLATIONS_EN[spinner_launching]="Launching"
TRANSLATIONS_EN[spinner_updating_apt_cache]="Updating APT cache"
TRANSLATIONS_EN[spinner_installing_packages]="Installing packages:"
TRANSLATIONS_EN[spinner_starting_docker]="Starting Docker daemon"
TRANSLATIONS_EN[spinner_docker_already_running]="Docker daemon already running"
TRANSLATIONS_EN[spinner_firewall_already_set]="Firewall already set"
TRANSLATIONS_EN[spinner_configuring_firewall]="Configuring firewall"
TRANSLATIONS_EN[spinner_auto_updates_already_set]="Auto-updates already set"
TRANSLATIONS_EN[spinner_setting_auto_updates]="Setting auto-updates"

TRANSLATIONS_EN[config_invalid_arguments]="Error: invalid number of arguments. Should be even number of keys and values."
TRANSLATIONS_EN[config_env_download_failed]="Failed to download the .env template:"
TRANSLATIONS_EN[config_domain_already_used]="Domain"
TRANSLATIONS_EN[config_domains_must_be_unique]="Each domain must be unique: panel domain, subscription domain, and selfsteal domain must all be different."
TRANSLATIONS_EN[config_node_port_available]="Required Node API port 2222 is available"
TRANSLATIONS_EN[config_node_port_in_use]="Required Node API port 2222 is already in use!"
TRANSLATIONS_EN[config_separate_installation_port_required]="For separate panel and node installation, port"
TRANSLATIONS_EN[config_free_port_and_retry]="Please free up port"
TRANSLATIONS_EN[config_installation_cannot_continue]="Installation cannot continue with occupied port"

TRANSLATIONS_EN[misc_qr_generation_failed]="QR code generation failed"

TRANSLATIONS_EN[network_error_port_number]="Error: Port must be a number."
TRANSLATIONS_EN[network_error_port_range]="Error: Port must be between 1 and 65535."
TRANSLATIONS_EN[network_using_default_port]="Using default port:"
TRANSLATIONS_EN[network_port_in_use]="port is already in use. Finding available port..."
TRANSLATIONS_EN[network_using_port]="Using port:"
TRANSLATIONS_EN[network_failed_find_port]="Failed to find an available port for"
TRANSLATIONS_EN[network_invalid_domain]="Invalid domain format. Please try again."
TRANSLATIONS_EN[network_failed_determine_ip]="Failed to determine domain or server IP address."
TRANSLATIONS_EN[network_make_sure_domain]="Make sure that the domain"
TRANSLATIONS_EN[network_points_to_server]="is properly configured and points to the server"
TRANSLATIONS_EN[network_continue_despite_ip]="Continue with this domain despite being unable to verify its IP address?"
TRANSLATIONS_EN[network_domain_points_cloudflare]="Domain"
TRANSLATIONS_EN[network_points_cloudflare_ip]="points to Cloudflare IP"
TRANSLATIONS_EN[network_disable_cloudflare]="Disable Cloudflare proxying - selfsteal domain proxying is not allowed."
TRANSLATIONS_EN[network_continue_despite_cloudflare]="Continue with this domain despite Cloudflare proxy configuration issue?"
TRANSLATIONS_EN[network_domain_points_server]="Domain"
TRANSLATIONS_EN[network_points_this_server]="points to this server IP"
TRANSLATIONS_EN[network_separate_installation_note]="For separate installation, selfsteal domain should point to the node server, not the panel server."
TRANSLATIONS_EN[network_continue_despite_current_server]="Continue with this domain despite it pointing to the current server?"
TRANSLATIONS_EN[network_domain_points_different]="Domain"
TRANSLATIONS_EN[network_points_different_ip]="points to IP address"
TRANSLATIONS_EN[network_differs_from_server]="which differs from the server IP"
TRANSLATIONS_EN[network_continue_despite_mismatch]="Continue with this domain despite the IP address mismatch?"

TRANSLATIONS_EN[api_empty_server_response]="Empty server response"
TRANSLATIONS_EN[api_registration_failed]="Registration failed: unknown error"
TRANSLATIONS_EN[api_failed_get_public_key]="Error: Failed to get public key."
TRANSLATIONS_EN[api_failed_extract_public_key]="Error: Failed to extract public key from response."
TRANSLATIONS_EN[api_empty_response_creating_node]="Error: Empty response from server when creating node."
TRANSLATIONS_EN[api_failed_create_node]="Error: Failed to create node, response:"
TRANSLATIONS_EN[api_empty_response_creating_profile]="Error: Empty response from server when creating config profile."
TRANSLATIONS_EN[api_failed_create_profile]="Error: Failed to create config profile."
TRANSLATIONS_EN[api_empty_response_getting_profiles]="Error: Empty response from server when getting config profiles."
TRANSLATIONS_EN[api_failed_delete_profile]="Error: Failed to delete config profile."
TRANSLATIONS_EN[api_empty_response_getting_squads]="Error: Empty response from server when getting squads."
TRANSLATIONS_EN[api_empty_response_updating_squad]="Error: Empty response from server when updating squad."
TRANSLATIONS_EN[api_failed_update_squad]="Error: Failed to update squad."
TRANSLATIONS_EN[api_empty_response_creating_host]="Error: Empty response from server when creating host."
TRANSLATIONS_EN[api_failed_create_host]="Error: Failed to create host."
TRANSLATIONS_EN[api_empty_response_creating_user]="Error: Empty response from server when creating user."
TRANSLATIONS_EN[api_failed_create_user_status]="Error: Failed to create user. HTTP status:"
TRANSLATIONS_EN[api_failed_create_user_format]="Error: Failed to create user, invalid response format:"
TRANSLATIONS_EN[api_failed_register_user]="Failed to register user."
TRANSLATIONS_EN[api_failed_create_token]="Error: Failed to create API token for Subscription Page."
TRANSLATIONS_EN[api_failed_generate_keys]="Error: Failed to generate x25519 keys via the panel API."
TRANSLATIONS_EN[api_failed_extract_keys]="Error: Failed to extract x25519 keys from the panel response."
TRANSLATIONS_EN[api_request_body_was]="Request body was:"
TRANSLATIONS_EN[api_response]="Response:"

TRANSLATIONS_EN[validation_value_min]="Value must be at least"
TRANSLATIONS_EN[validation_value_max]="Value must be at most"
TRANSLATIONS_EN[validation_enter_numeric]="Please enter a valid numeric value."
TRANSLATIONS_EN[validation_input_empty]="Input cannot be empty. Please enter a valid domain or IP address."
TRANSLATIONS_EN[validation_invalid_ip]="Invalid IP address format. IP must be in format X.X.X.X, where X is a number from 0 to 255."
TRANSLATIONS_EN[validation_invalid_domain]="Invalid domain name format. Domain must contain at least one dot and not start/end with dot or dash."
TRANSLATIONS_EN[validation_use_only_letters]="Use only letters, digits, dots, and dashes."
TRANSLATIONS_EN[validation_invalid_domain_ip]="Invalid domain or IP address format."
TRANSLATIONS_EN[validation_domain_format]="Domain must contain at least one dot and not start/end with dot or dash."
TRANSLATIONS_EN[validation_ip_format]="IP address must be in format X.X.X.X, where X is a number from 0 to 255."
TRANSLATIONS_EN[validation_max_attempts_default]="Maximum number of attempts exceeded. Using default value:"
TRANSLATIONS_EN[validation_max_attempts_no_input]="Maximum number of attempts exceeded. No valid input provided."
TRANSLATIONS_EN[validation_cannot_continue]="Installation cannot continue without a valid domain or IP address."

TRANSLATIONS_EN[vless_failed_generate_keys]="Error: Failed to generate keys."
TRANSLATIONS_EN[vless_empty_response_xray]="Error: Empty response from server when updating Xray config."
TRANSLATIONS_EN[vless_failed_update_xray]="Error: Failed to update Xray configuration."

TRANSLATIONS_EN[node_port_2222_in_use]="Required Node API port 2222 is already in use!"
TRANSLATIONS_EN[node_separate_port_2222]="For separate node installation, port 2222 must be available."
TRANSLATIONS_EN[node_free_port_2222]="Please free up port 2222 and try again."
TRANSLATIONS_EN[node_cannot_continue_2222]="Installation cannot continue with occupied port 2222"
TRANSLATIONS_EN[node_enter_ssl_cert]="Enter the Secret Key (from node card / node creation window / panel installation script) and press Enter:"
TRANSLATIONS_EN[node_ssl_cert_valid]="✓ Secret Key format is valid"
TRANSLATIONS_EN[node_ssl_cert_invalid]="✗ Invalid Secret Key format. Please try again."
TRANSLATIONS_EN[node_ssl_cert_expected]="Expected format: eyJub2RlQ2VydFBldW0iOiIuLi4..."
TRANSLATIONS_EN[node_port_info]="• Node port:"
TRANSLATIONS_EN[node_directory_info]="• Node directory:"
TRANSLATIONS_EN[node_logrotate_configured]="Log rotation configured for /var/log/remnanode (used when Xray file logs are enabled)"

TRANSLATIONS_EN[container_error_provide_args]="Error: provide directory and display name"
TRANSLATIONS_EN[container_error_directory_not_found]="Error: directory \"%s\" not found"
TRANSLATIONS_EN[container_error_compose_not_found]="Error: docker-compose.yml not found in \"%s\""
TRANSLATIONS_EN[container_error_docker_not_installed]="Error: Docker is not installed or not in PATH"
TRANSLATIONS_EN[container_error_docker_not_running]="Error: Docker daemon is not running"
TRANSLATIONS_EN[container_rate_limit_error]="✖ Docker Hub rate limit while pulling images for \"%s\"."
TRANSLATIONS_EN[container_rate_limit_cause]="Cause: pull rate limit exceeded."
TRANSLATIONS_EN[container_rate_limit_solutions]="Possible solutions:"
TRANSLATIONS_EN[container_rate_limit_wait]="1. Wait ~6 h and retry"
TRANSLATIONS_EN[container_rate_limit_login]="2. docker login"
TRANSLATIONS_EN[container_rate_limit_vpn]="3. Use VPN / other IP"
TRANSLATIONS_EN[container_rate_limit_mirror]="4. Set up a mirror"
TRANSLATIONS_EN[container_success_up]="✔ \"%s\" is up (services: %s)."
TRANSLATIONS_EN[container_failed_start]="✖ \"%s\" failed to start entirely."
TRANSLATIONS_EN[container_compose_output]="→ docker compose output:"
TRANSLATIONS_EN[container_problematic_services]="→ Problematic services status:"

TRANSLATIONS_EN[exiting]="Exiting."
TRANSLATIONS_EN[creating_user]="Creating user:"
TRANSLATIONS_EN[please_wait]="Please wait..."
TRANSLATIONS_EN[operation_completed]="Operation completed."

TRANSLATIONS_EN[node_enter_selfsteal_domain]="Enter Selfsteal domain, e.g. domain.example.com"
TRANSLATIONS_EN[node_enter_panel_ip]="Enter the IP address of the panel server (for configuring firewall)"
TRANSLATIONS_EN[node_allow_connections]="Allow connections from panel server to node port 2222..."
TRANSLATIONS_EN[node_press_enter_return]="Press Enter to return to the main menu..."

TRANSLATIONS_EN[vless_enter_node_host]="Enter the IP address or domain of the node server (if different from Selfsteal domain)"
TRANSLATIONS_EN[vless_public_key_required]="Secret Key (SECRET_KEY) - required for node installation:"
TRANSLATIONS_EN[vless_public_key_instruction]="Copy this Secret Key and paste it during node installation WITHOUT quotes"

TRANSLATIONS_EN[container_name_remnawave_panel]="Remnawave Panel"
TRANSLATIONS_EN[container_name_subscription_page]="Subscription Page"
TRANSLATIONS_EN[container_name_remnawave_node]="Remnawave Node"

TRANSLATIONS_EN[selfsteal_installation_stopped]="Installation stopped"
TRANSLATIONS_EN[selfsteal_domain_info]="• Domain:"
TRANSLATIONS_EN[selfsteal_directory_info]="• Directory:"

TRANSLATIONS_EN[web_server_title]="Select the web server:"
TRANSLATIONS_EN[web_server_angie_desc]="Built-in ACME, error pages look like stock nginx"
TRANSLATIONS_EN[web_server_caddy_desc]="Automatic HTTPS, rejects TLS handshakes without SNI (no default_sni + strict_sni_host on)"
TRANSLATIONS_EN[caddy_hash_password_failed]="Failed to hash the Basic Auth password with Caddy"

TRANSLATIONS_EN[node_vless_mode_title]="Set up the web server for which VLESS transport?"
TRANSLATIONS_EN[node_vless_mode_reality]="REALITY"
TRANSLATIONS_EN[node_vless_mode_reality_desc]="VLESS + REALITY on port 443 targeting 127.0.0.1:9443 (self-steal with domain or domainless Traefik)"
TRANSLATIONS_EN[node_reality_mode_title]="Select REALITY installation mode:"
TRANSLATIONS_EN[node_reality_mode_selfsteal]="Self-steal with domain (Angie / Caddy)"
TRANSLATIONS_EN[node_reality_mode_selfsteal_desc]="Standard self-steal with Let's Encrypt certificate on 127.0.0.1:9443; rejects TLS handshakes without SNI (strict domain SNI only)"
TRANSLATIONS_EN[node_reality_mode_traefik]="Without domain — Traefik (TRAEFIK DEFAULT CERT)"
TRANSLATIONS_EN[node_reality_mode_traefik_desc]="No domain required. Traefik serves TLS 1.3 + HTTP/2 on 127.0.0.1:9443 with TRAEFIK DEFAULT CERT; works by server IP with empty or random IP SNI"
TRANSLATIONS_EN[node_reality_profile_title]="Inbound for the panel's config profile (VLESS REALITY self-steal, strict SNI):"
TRANSLATIONS_EN[node_reality_profile_hint]="Web server rejects TLS handshakes without SNI (ssl_reject_handshake on / Caddy strict_sni_host on), serves Akami Converter on /, and returns HTTP 401 on spiderX."
TRANSLATIONS_EN[node_reality_profile_host]="In the panel host, set port 443, security REALITY, flow xtls-rprx-vision, and SNI:"
TRANSLATIONS_EN[node_reality_profile_spiderx]="SpiderX path:"
TRANSLATIONS_EN[node_reality_traefik_profile_title]="Inbound for the panel's config profile (VLESS REALITY + Traefik, no domain):"
TRANSLATIONS_EN[node_reality_traefik_profile_hint]="Traefik serves TRAEFIK DEFAULT CERT on 127.0.0.1:9443 (HTTP 401 on spiderX, 404 elsewhere). Standard Inbound with dest \"9443\" and serverNames: [\"\"] works as-is (minClientVer \"0.0.0\" recommended)."
TRANSLATIONS_EN[node_reality_traefik_host_title]="Host / Outbound VLESS settings (connect by IP):"
TRANSLATIONS_EN[node_reality_traefik_sni_hint]="(any random IP or empty \"\" — TLS clients omit SNI for IP addresses)"
TRANSLATIONS_EN[traefik_cert_info]="• TLS certificate:"
TRANSLATIONS_EN[node_vless_mode_tls]="TLS"
TRANSLATIONS_EN[node_vless_mode_tls_desc]="Xray serves TLS on port 443 with the certificate issued by the web server and falls back to it on 127.0.0.1:9443 over plain HTTP"
TRANSLATIONS_EN[node_vless_mode_xhttp]="XHTTP (REALITY)"
TRANSLATIONS_EN[node_vless_mode_xhttp_desc]="The web server serves TLS + HTTP/2 on 127.0.0.1:9443 as the REALITY target, Xray serves VLESS + XHTTP + REALITY on port 443"
TRANSLATIONS_EN[node_vless_mode_xhttp_nginx]="XHTTP Direct (Nginx TLS)"
TRANSLATIONS_EN[node_vless_mode_xhttp_nginx_desc]="Nginx terminates TLS 1.3 (X25519MLKEM768) + HTTP/2 on port 443, serves decoy site on / and proxies XHTTP (stream-one) to Xray via Unix socket"
TRANSLATIONS_EN[node_tls_certificate_missing]="Xray cannot start a TLS inbound without the certificate. Once the web server issues it, restart the node: cd /opt/remnanode && docker compose restart"
TRANSLATIONS_EN[node_tls_profile_title]="Inbound for the panel's config profile (VLESS TLS):"
TRANSLATIONS_EN[node_tls_profile_hint]="Paths are inside the remnanode container, the certificate volume is already mounted. Add clients and flow in the panel as needed."
TRANSLATIONS_EN[node_tls_profile_host]="Use security TLS and SNI in the panel host:"
TRANSLATIONS_EN[node_xhttp_profile_title]="Inbound for the panel's config profile (VLESS XHTTP + REALITY):"
TRANSLATIONS_EN[node_xhttp_profile_hint]="Xray listens on port 443 with REALITY targeting the web server on 127.0.0.1:9443. Leave flow empty; add clients in the panel."
TRANSLATIONS_EN[node_xhttp_profile_host]="In the panel host, set port 443, security REALITY, ALPN h2, fingerprint chrome/firefox, and SNI:"
TRANSLATIONS_EN[node_xhttp_profile_pbk]="Public Key (pbk):"
TRANSLATIONS_EN[node_xhttp_profile_sid]="Short ID (sid):"
TRANSLATIONS_EN[node_xhttp_profile_path]="XHTTP path:"
TRANSLATIONS_EN[node_xhttp_nginx_profile_title]="Inbound for the panel's config profile (VLESS XHTTP Direct behind Nginx):"
TRANSLATIONS_EN[node_xhttp_nginx_profile_hint]="Xray listens on Unix socket /dev/shm/xray-xhttp.sock,0666 behind Nginx TLS 1.3 reverse proxy. Add clients in the panel."
TRANSLATIONS_EN[node_xhttp_nginx_tcp_note]="Note: if the panel requires port > 0, replace listen/port with 127.0.0.1 / 10080 and update upstream xray_xhttp in /opt/remnanode/selfsteal/conf.d/xhttp.conf to server 127.0.0.1:10080;"
TRANSLATIONS_EN[node_xhttp_nginx_policy_title]="Recommended root policy for Remnawave Config Profile (low RAM & synced timeouts):"
TRANSLATIONS_EN[node_xhttp_nginx_host_title]="Host settings in Remnawave panel:"
TRANSLATIONS_EN[node_xhttp_nginx_host_security_warn]="IMPORTANT: set securityLayer to TLS (NOT DEFAULT!), because the inbound uses security: none behind Nginx."
TRANSLATIONS_EN[node_xhttp_nginx_extra_title]="XHTTP Extra Params (paste into the Host UI field):"
TRANSLATIONS_EN[nginx_installing_certbot]="Installing certbot for Let's Encrypt certificates..."
TRANSLATIONS_EN[nginx_certbot_installed]="Certbot installed"
TRANSLATIONS_EN[nginx_certbot_install_failed]="Failed to install certbot"
TRANSLATIONS_EN[nginx_config_test_failed]="Nginx configuration test failed"
TRANSLATIONS_EN[nginx_certbot_retry_hint]="Check DNS records and port 80, then issue the certificate and enable HTTPS config:"
TRANSLATIONS_EN[nginx_certbot_retry_prompt]="Certificate issuance failed. Retry issuing the Let's Encrypt certificate now?"
TRANSLATIONS_EN[nginx_site_directory_info]="• Decoy site directory:"
TRANSLATIONS_EN[fallback_site_installing]="Downloading Akami Converter fallback site into /var/www/site..."
TRANSLATIONS_EN[fallback_site_installed]="Fallback site installed:"
TRANSLATIONS_EN[fallback_site_kept]="Existing custom fallback site kept in:"
TRANSLATIONS_EN[fallback_site_download_failed]="Failed to download fallback site assets from GitHub; kept minimal fallback page"
TRANSLATIONS_EN[xhttp_sysctl_prompt]="Apply kernel sysctl tuning (99-xhttp-sysctl.conf: BBR, buffers, tcp_mtu_probing)?"
TRANSLATIONS_EN[xhttp_sysctl_applied]="Sysctl profile /etc/sysctl.d/99-xhttp-sysctl.conf applied"
TRANSLATIONS_EN[xhttp_sysctl_partial]="Sysctl profile saved to /etc/sysctl.d/99-xhttp-sysctl.conf (some kernel parameters may not be supported on this VPS)"
TRANSLATIONS_EN[xhttp_sysctl_skipped]="Skipped sysctl tuning (configs/99-xhttp-sysctl.conf is available in the repository)"

TRANSLATIONS_EN[waiting_for_web_server]="Waiting for the web server to be ready..."
TRANSLATIONS_EN[error_web_server_timeout]="Timeout waiting for the web server. It may have failed to start."
TRANSLATIONS_EN[web_server_ready]="Web server is ready"
TRANSLATIONS_EN[waiting_for_certificates]="Waiting for Let's Encrypt certificates..."
TRANSLATIONS_EN[certificates_ready]="Certificates issued, renewal is automatic"
TRANSLATIONS_EN[certificates_timeout]="Certificates not issued yet:"
TRANSLATIONS_EN[certificates_timeout_hint]="Check DNS records and that port 80 is reachable. The web server keeps retrying on its own. Logs:"

TRANSLATIONS_EN[warp_title]="WARP Integration Setup"
TRANSLATIONS_EN[warp_checking_installation]="Checking panel installation..."
TRANSLATIONS_EN[warp_panel_not_found]="Panel installation not found"
TRANSLATIONS_EN[warp_panel_not_running]="Panel is not running"
TRANSLATIONS_EN[warp_credentials_not_found]="Panel credentials not found"
TRANSLATIONS_EN[warp_terms_title]="Cloudflare WARP Terms of Service"
TRANSLATIONS_EN[warp_terms_text]="This project is in no way affiliated with Cloudflare.\nBy proceeding, you agree to Cloudflare's Terms of Service:"
TRANSLATIONS_EN[warp_terms_url]="https://www.cloudflare.com/application/terms/"
TRANSLATIONS_EN[warp_terms_confirm]="Do you agree to the terms and want to continue?"
TRANSLATIONS_EN[warp_terms_declined]="WARP integration cancelled"
TRANSLATIONS_EN[warp_downloading_wgcf]="Downloading wgcf utility..."
TRANSLATIONS_EN[warp_installing_wgcf]="Installing wgcf..."
TRANSLATIONS_EN[warp_authenticating_panel]="Authenticating with panel..."
TRANSLATIONS_EN[warp_registering_account]="Registering WARP account..."
TRANSLATIONS_EN[warp_generating_config]="Generating WireGuard configuration..."
TRANSLATIONS_EN[warp_getting_current_config]="Getting current XRAY configuration..."
TRANSLATIONS_EN[warp_updating_config]="Updating XRAY configuration with WARP..."
TRANSLATIONS_EN[warp_success]="WARP integration added successfully!"
TRANSLATIONS_EN[warp_success_details]="WARP outbound has been added to your XRAY configuration.\nYou can add more domains in the panel, by editing the Xray config."
TRANSLATIONS_EN[warp_failed_download]="Failed to download wgcf"
TRANSLATIONS_EN[warp_failed_install]="Failed to install wgcf"
TRANSLATIONS_EN[warp_failed_register]="Failed to register WARP account"
TRANSLATIONS_EN[warp_failed_generate]="Failed to generate WireGuard configuration"
TRANSLATIONS_EN[warp_failed_get_config]="Failed to get current XRAY configuration"
TRANSLATIONS_EN[warp_failed_update_config]="Failed to update XRAY configuration"
TRANSLATIONS_EN[warp_failed_auth]="Failed to authenticate with panel"
TRANSLATIONS_EN[warp_already_configured]="WARP is already configured in XRAY"

TRANSLATIONS_EN[warp_docker_title]="Docker WARP Native Integration"
TRANSLATIONS_EN[warp_docker_subtitle]="GitHub: https://github.com/xxphantom/docker-warp-native"
TRANSLATIONS_EN[warp_docker_downloading]="Downloading docker-compose.yml..."
TRANSLATIONS_EN[warp_docker_download_failed]="Failed to download docker-compose.yml"
TRANSLATIONS_EN[warp_docker_starting]="Starting WARP container..."
TRANSLATIONS_EN[warp_docker_start_failed]="Failed to start WARP container"
TRANSLATIONS_EN[warp_docker_logs]="Container logs:"
TRANSLATIONS_EN[warp_docker_no_docker]="Docker is not installed"
TRANSLATIONS_EN[warp_docker_already_installed]="Docker WARP Native is already installed"
TRANSLATIONS_EN[warp_docker_reinstall]="Do you want to reinstall it?"
TRANSLATIONS_EN[warp_docker_config_title]="WARP Configuration for XRAY"
TRANSLATIONS_EN[warp_docker_config_info]="To use WARP in your XRAY configuration, add the following:"
TRANSLATIONS_EN[warp_docker_outbound_title]="Outbound configuration"
TRANSLATIONS_EN[warp_docker_routing_title]="Routing rule example"
TRANSLATIONS_EN[warp_docker_config_note]="Note: Replace 'example.com' with domains you want to route through WARP"
TRANSLATIONS_EN[warp_docker_success]="Docker WARP Native installed successfully!"
TRANSLATIONS_EN[warp_docker_success_details]="WARP outbound has been added. ipinfo.io will route through WARP"
TRANSLATIONS_EN[warp_docker_profile_not_found]="Profile not found"
TRANSLATIONS_EN[warp_docker_updating_config_only]="Updating configuration only (container already running)"
TRANSLATIONS_EN[warp_docker_config_added]="WARP configuration has been added to the profile:"
TRANSLATIONS_EN[warp_docker_outbound_added]="Outbound added"
TRANSLATIONS_EN[warp_docker_routing_added]="Routing rule added"
TRANSLATIONS_EN[warp_docker_edit_domains]="Edit domains in the panel to route specific sites through WARP"
TRANSLATIONS_EN[warp_docker_config_updated]="Profile has been updated with WARP configuration"

TRANSLATIONS_EN[spinner_getting_nodes]="Getting list of nodes..."
TRANSLATIONS_EN[api_empty_response_getting_nodes]="Empty response when getting nodes"
TRANSLATIONS_EN[warp_select_nodes_title]="Select nodes for WARP integration:"
TRANSLATIONS_EN[warp_all_nodes]="All nodes"
TRANSLATIONS_EN[warp_node_local]="(local)"
TRANSLATIONS_EN[warp_no_nodes_found]="No nodes found in the panel"
TRANSLATIONS_EN[warp_select_node_prompt]="Enter node number: "
TRANSLATIONS_EN[warp_invalid_selection]="Invalid selection"
TRANSLATIONS_EN[warp_panel_only_detected]="Panel-only installation detected"
TRANSLATIONS_EN[warp_node_only_detected]="Node-only installation detected"
TRANSLATIONS_EN[warp_installing_container_only]="Installing Docker WARP container only..."
TRANSLATIONS_EN[warp_remote_nodes_warning]="For remote nodes, you must run this script on each node server to install Docker WARP"
TRANSLATIONS_EN[warp_docker_repo_link]="Docker WARP repository: https://github.com/xxphantom/docker-warp-native"
TRANSLATIONS_EN[warp_config_will_update]="Xray configuration will be updated for selected nodes"
TRANSLATIONS_EN[warp_manual_config_needed]="You need to update the Xray configuration manually or run this script with panel access"
TRANSLATIONS_EN[warp_container_installed_node_only]="Docker WARP container installed. Panel configuration update required."
TRANSLATIONS_EN[warp_single_local_node_detected]="Local node detected"
TRANSLATIONS_EN[warp_single_remote_node_detected]="Remote node detected"
TRANSLATIONS_EN[warp_found_profiles]="Found unique profiles"
TRANSLATIONS_EN[warp_profile_updated]="Profile updated for nodes"
TRANSLATIONS_EN[warp_affected_nodes_profiles]="Affected nodes and profiles"
TRANSLATIONS_EN[warp_nodes]="Nodes"
TRANSLATIONS_EN[warp_profile]="profile"
TRANSLATIONS_EN[warp_nodes_lowercase]="nodes"

TRANSLATIONS_EN[main_menu_panel_access]="Emergency panel access (port 8443)"
TRANSLATIONS_EN[panel_access_menu_title]="Emergency Panel Access (Port 8443)"
TRANSLATIONS_EN[panel_access_open]="Enable emergency access"
TRANSLATIONS_EN[panel_access_close]="Disable emergency access"
TRANSLATIONS_EN[panel_access_port_opened]="Emergency access enabled successfully"
TRANSLATIONS_EN[panel_access_port_closed]="Emergency access disabled successfully"
TRANSLATIONS_EN[panel_access_link]="Panel access link:"
TRANSLATIONS_EN[panel_access_warning]="WARNING: Don't forget to disable emergency access after you're done!"
TRANSLATIONS_EN[panel_access_already_open]="Emergency access is already enabled"
TRANSLATIONS_EN[panel_access_already_closed]="Emergency access is already disabled"
TRANSLATIONS_EN[panel_access_enabling]="Enabling emergency access..."
TRANSLATIONS_EN[panel_access_disabling]="Disabling emergency access..."
TRANSLATIONS_EN[panel_access_dir_not_found]="Panel directory not found. Install panel first."
TRANSLATIONS_EN[panel_access_back]="Back to main menu"


# Including module: ru.sh



TRANSLATIONS_RU[error_root_required]="Ошибка: Этот скрипт должен быть запущен от имени root (sudo)"
TRANSLATIONS_RU[error_invalid_choice]="Неверный выбор, попробуйте снова."
TRANSLATIONS_RU[error_empty_response]="Ошибка: Пустой ответ от сервера при создании пользователя."
TRANSLATIONS_RU[error_failed_create_user]="Ошибка: Не удалось создать пользователя. HTTP статус:"
TRANSLATIONS_RU[error_passwords_no_match]="Пароли не совпадают. Попробуйте снова."
TRANSLATIONS_RU[error_enter_yn]="Пожалуйста, введите 'y' или 'n'."
TRANSLATIONS_RU[error_enter_number_between]="Пожалуйста, введите число от"

TRANSLATIONS_RU[main_menu_title]="Remnawave Panel Installer by uphantom v"
TRANSLATIONS_RU[main_menu_script_branch]="Ветка скрипта:"
TRANSLATIONS_RU[main_menu_panel_branch]="Ветка панели:"
TRANSLATIONS_RU[main_menu_install_components]="Установить Панель/Ноду"
TRANSLATIONS_RU[main_menu_update_components]="Обновить Панель/Ноду"
TRANSLATIONS_RU[main_menu_restart_panel]="Перезапустить панель"
TRANSLATIONS_RU[main_menu_remove_panel]="Удалить панель"
TRANSLATIONS_RU[main_menu_rescue_cli]="Remnawave Rescue CLI [Сброс админа]"
TRANSLATIONS_RU[main_menu_show_credentials]="Показать учетные данные панели"
TRANSLATIONS_RU[main_menu_warp_integration]="Добавить WARP интеграцию (Native WARP in Docker)"
TRANSLATIONS_RU[main_menu_exit]="Выход"
TRANSLATIONS_RU[main_menu_select_option]="Выберите опцию:"

TRANSLATIONS_RU[install_menu_title]="Установка панели/ноды"
TRANSLATIONS_RU[install_menu_panel_only]="Только панель:"
TRANSLATIONS_RU[install_menu_panel_full_security]="Панель с Basic Auth, без учётных данных 401 (рекомендуется)"
TRANSLATIONS_RU[install_menu_panel_simple_security]="Панель с секретной ссылкой, без ссылки 403"
TRANSLATIONS_RU[install_menu_node_only]="Только нода:"
TRANSLATIONS_RU[install_menu_node_separate]="Только нода (для отдельного сервера)"
TRANSLATIONS_RU[install_menu_all_in_one]="All-in-One:"
TRANSLATIONS_RU[install_menu_panel_node_full]="Панель + Нода с Basic Auth, без учётных данных 401"
TRANSLATIONS_RU[install_menu_panel_node_simple]="Панель + Нода с секретной ссылкой, без ссылки 403"
TRANSLATIONS_RU[install_menu_back]="Назад в главное меню"

TRANSLATIONS_RU[update_menu_title]="Обновление панели/ноды"
TRANSLATIONS_RU[update_menu_panel_only]="Только панель:"
TRANSLATIONS_RU[update_menu_panel_update]="Обновить панель (также обновит ноду, если на том же сервере)"
TRANSLATIONS_RU[update_menu_node_only]="Только нода:"
TRANSLATIONS_RU[update_menu_node_separate]="Обновить ноду (отдельный сервер или All-in-One)"
TRANSLATIONS_RU[update_menu_back]="Назад в главное меню"

TRANSLATIONS_RU[prompt_yes_no_suffix]=" (y/n): "
TRANSLATIONS_RU[prompt_yes_no_default_suffix]=" (y/n) ["
TRANSLATIONS_RU[prompt_enter_to_continue]="Нажмите Enter для продолжения..."
TRANSLATIONS_RU[prompt_enter_to_return]="Нажмите Enter для возврата в меню..."

TRANSLATIONS_RU[success_bbr_enabled]="BBR успешно включен"
TRANSLATIONS_RU[success_bbr_disabled]="BBR отключен, активен cubic + fq_codel"
TRANSLATIONS_RU[success_credentials_saved]="Учетные данные сохранены в файле:"
TRANSLATIONS_RU[success_installation_complete]="Установка завершена. Нажмите Enter для продолжения..."

TRANSLATIONS_RU[warning_telegram_token_empty]="Токен бота не введён — уведомления Telegram будут отключены."
TRANSLATIONS_RU[warning_bbr_not_configured]="BBR не был настроен в /etc/sysctl.conf"
TRANSLATIONS_RU[warning_enter_different_domain]="Пожалуйста, введите другой домен для"

TRANSLATIONS_RU[info_removing_bbr_config]="Удаление конфигурации BBR из /etc/sysctl.conf…"
TRANSLATIONS_RU[info_installation_directory]="Директория установки:"

TRANSLATIONS_RU[bbr_enable]="Включить BBR"
TRANSLATIONS_RU[bbr_disable]="Отключить BBR"

TRANSLATIONS_RU[telegram_bot_token]="Введите токен вашего Telegram бота (нажмите Enter, чтобы пропустить уведомления): "
TRANSLATIONS_RU[telegram_nodes_chat_id]="Введите ID чата для уведомлений о событиях нод: "
TRANSLATIONS_RU[telegram_enable_user_notifications]="Хотите ли вы включить уведомления о событиях пользователей?"
TRANSLATIONS_RU[telegram_users_chat_id]="Введите ID чата для уведомлений о событиях пользователей: "
TRANSLATIONS_RU[telegram_enable_crm_notifications]="Хотите ли вы включить CRM уведомления?"
TRANSLATIONS_RU[telegram_crm_chat_id]="Введите ID чата для CRM уведомлений: "
TRANSLATIONS_RU[telegram_enable_service_notifications]="Хотите ли вы включить сервисные уведомления?"
TRANSLATIONS_RU[telegram_service_chat_id]="Введите ID чата для сервисных уведомлений: "
TRANSLATIONS_RU[telegram_enable_tblocker_notifications]="Хотите ли вы включить уведомления Torrent Blocker? (сам сервис tblocker устанавливается на ноды отдельно)"
TRANSLATIONS_RU[telegram_tblocker_chat_id]="Введите ID чата для уведомлений Torrent Blocker: "
TRANSLATIONS_RU[telegram_thread_id]="Введите ID топика (оставьте пустым для пропуска): "
TRANSLATIONS_RU[telegram_use_topics]="Хотите ли вы использовать темы Telegram?"

TRANSLATIONS_RU[domain_panel_prompt]="Введите домен панели (будет использоваться на сервере панели), например panel.example.com"
TRANSLATIONS_RU[domain_subscription_prompt]="Введите домен подписки (будет использоваться на сервере панели), например sub.example.com"
TRANSLATIONS_RU[domain_selfsteal_prompt]="Введите домен Selfsteal (будет использоваться на сервере ноды), например domain.example.com"

TRANSLATIONS_RU[auth_admin_username]="Введите имя пользователя администратора: "
TRANSLATIONS_RU[auth_admin_password]="Введите пароль администратора: "
TRANSLATIONS_RU[auth_confirm_password]="Пожалуйста, подтвердите ваш пароль"

TRANSLATIONS_RU[panel_invalid_auth_type]="Неверный тип аутентификации"
TRANSLATIONS_RU[panel_auth_type_options]="Допустимые варианты: 'cookie' или 'full'"

TRANSLATIONS_RU[results_secure_login_link]="Безопасная ссылка для входа (с секретным ключом):"
TRANSLATIONS_RU[results_user_subscription_url]="URL подписки пользователя:"
TRANSLATIONS_RU[results_admin_login]="Логин администратора:"
TRANSLATIONS_RU[results_admin_password]="Пароль администратора:"
TRANSLATIONS_RU[results_basic_auth_login]="Логин Basic Auth:"
TRANSLATIONS_RU[results_basic_auth_password]="Пароль Basic Auth:"
TRANSLATIONS_RU[results_remnawave_admin_login]="Логин администратора Remnawave:"
TRANSLATIONS_RU[results_remnawave_admin_password]="Пароль администратора Remnawave:"
TRANSLATIONS_RU[results_panel_url]="URL панели:"

TRANSLATIONS_RU[qr_subscription_url]="QR-код URL подписки"

TRANSLATIONS_RU[password_min_length]="Пароль должен содержать не менее"
TRANSLATIONS_RU[password_min_length_suffix]="символов."
TRANSLATIONS_RU[password_need_digit]="Пароль должен содержать хотя бы одну цифру."
TRANSLATIONS_RU[password_need_lowercase]="Пароль должен содержать хотя бы одну строчную букву."
TRANSLATIONS_RU[password_need_uppercase]="Пароль должен содержать хотя бы одну заглавную букву."
TRANSLATIONS_RU[password_try_again]="Попробуйте снова."

TRANSLATIONS_RU[port_panel_prompt]="Введите порт панели (по умолчанию: 443): "
TRANSLATIONS_RU[port_node_prompt]="Введите порт ноды (по умолчанию: 2222): "

TRANSLATIONS_RU[installation_preparing]="Подготовка установки..."
TRANSLATIONS_RU[installation_starting_services]="Запуск сервисов..."
TRANSLATIONS_RU[installation_configuring]="Настройка..."

TRANSLATIONS_RU[credentials_found]="Учетные данные панели найдены:"
TRANSLATIONS_RU[credentials_not_found]="Файл учетных данных не найден!"
TRANSLATIONS_RU[credentials_file_location]="Файл учетных данных не существует по адресу:"
TRANSLATIONS_RU[credentials_reasons]="Обычно это означает:"
TRANSLATIONS_RU[credentials_reason_not_installed]="Панель еще не установлена"
TRANSLATIONS_RU[credentials_reason_incomplete]="Установка не была завершена успешно"
TRANSLATIONS_RU[credentials_reason_deleted]="Файл учетных данных был удален вручную"
TRANSLATIONS_RU[credentials_try_install]="Попробуйте сначала установить панель, используя опцию 1 из главного меню."

TRANSLATIONS_RU[cli_container_not_running]="Контейнер Remnawave не запущен!"
TRANSLATIONS_RU[cli_ensure_panel_running]="Пожалуйста, убедитесь, что панель установлена и запущена."
TRANSLATIONS_RU[cli_session_completed]="Сессия CLI завершена успешно"
TRANSLATIONS_RU[cli_session_failed]="Сессия CLI завершилась неудачно или была прервана"

TRANSLATIONS_RU[removal_installation_detected]="Обнаружена установка RemnaWave."
TRANSLATIONS_RU[removal_confirm_delete]="Вы уверены, что хотите полностью УДАЛИТЬ Remnawave? ЭТО УДАЛИТ ВСЕ ДАННЫЕ!!! Продолжить?"
TRANSLATIONS_RU[removal_previous_detected]="Обнаружена предыдущая установка RemnaWave."
TRANSLATIONS_RU[removal_confirm_continue]="Для продолжения необходимо УДАЛИТЬ предыдущую установку Remnawave. ЭТО УДАЛИТ ВСЕ ДАННЫЕ!!! Продолжить?"
TRANSLATIONS_RU[removal_complete_success]="Remnawave был полностью удален из вашей системы. Нажмите любую клавишу для продолжения..."
TRANSLATIONS_RU[removal_previous_success]="Предыдущая установка удалена."
TRANSLATIONS_RU[removal_no_installation]="Установка Remnawave не обнаружена в этой системе."
TRANSLATIONS_RU[removal_keep_web_server_data]="✓ Данные веб-сервера (сертификаты) будут сохранены."

TRANSLATIONS_RU[restart_panel_dir_not_found]="Ошибка: директория панели не найдена в /opt/remnawave!"
TRANSLATIONS_RU[restart_install_panel_first]="Пожалуйста, сначала установите панель Remnawave."
TRANSLATIONS_RU[restart_compose_not_found]="Ошибка: docker-compose.yml не найден в директории панели!"
TRANSLATIONS_RU[restart_installation_corrupted]="Установка панели может быть повреждена или неполная."
TRANSLATIONS_RU[restart_starting_panel]="Запуск основной панели..."
TRANSLATIONS_RU[restart_starting_subscription]="Запуск страницы подписки..."
TRANSLATIONS_RU[restart_success]="Панель успешно перезапущена"

TRANSLATIONS_RU[main_menu_view_logs]="Просмотр логов"
TRANSLATIONS_RU[logs_dir_not_found]="Ошибка: директория установки не найдена! Ни /opt/remnawave, ни /opt/remnanode не существует."
TRANSLATIONS_RU[logs_container_not_running]="Ошибка: контейнеры не запущены!"
TRANSLATIONS_RU[logs_viewing]="Просмотр логов контейнеров..."
TRANSLATIONS_RU[logs_exit_hint]="Нажмите Ctrl+C для выхода"
TRANSLATIONS_RU[logs_select_component]="Выберите компонент для просмотра логов:"
TRANSLATIONS_RU[logs_option_panel]="Панель (backend, база данных, redis)"
TRANSLATIONS_RU[logs_option_node]="Нода"
TRANSLATIONS_RU[logs_option_back]="Назад"

TRANSLATIONS_RU[update_panel_dir_not_found]="Ошибка: директория панели не найдена в /opt/remnawave!"
TRANSLATIONS_RU[update_node_dir_not_found]="Ошибка: директория ноды не найдена в /opt/remnanode!"
TRANSLATIONS_RU[update_install_first]="Пожалуйста, сначала установите компоненты."
TRANSLATIONS_RU[update_compose_not_found]="Ошибка: docker-compose.yml не найден!"
TRANSLATIONS_RU[update_installation_corrupted]="Установка может быть повреждена или неполная."
TRANSLATIONS_RU[update_warning_title]="⚠️  ВАЖНО: Перед обновлением"
TRANSLATIONS_RU[update_warning_backup]="• Убедитесь, что у вас есть резервные копии данных"
TRANSLATIONS_RU[update_warning_changelog]="• Прочитайте changelog перед обновлением:"
TRANSLATIONS_RU[update_warning_panel_releases]="  Панель: https://github.com/remnawave/backend/releases/"
TRANSLATIONS_RU[update_warning_node_releases]="  Нода: https://github.com/remnawave/node/releases/"
TRANSLATIONS_RU[update_warning_downtime]="• Процесс обновления вызовет временную недоступность сервисов"
TRANSLATIONS_RU[update_warning_confirm]="Хотите ли вы продолжить обновление?"
TRANSLATIONS_RU[update_checking_images]="Проверка обновлений образов..."
TRANSLATIONS_RU[update_pulling_images]="Загрузка последних образов..."
TRANSLATIONS_RU[update_no_updates_available]="Обновления недоступны - все образы уже актуальны"
TRANSLATIONS_RU[update_images_updated]="Новые образы загружены, выполняется перезапуск..."
TRANSLATIONS_RU[update_pull_failed]="Не удалось загрузить образы"
TRANSLATIONS_RU[update_stopping_services]="Остановка сервисов..."
TRANSLATIONS_RU[update_starting_services]="Запуск обновленных сервисов..."
TRANSLATIONS_RU[update_panel_success]="Панель успешно обновлена"
TRANSLATIONS_RU[update_node_success]="Нода успешно обновлена"
TRANSLATIONS_RU[update_all_success]="Панель и нода успешно обновлены"
TRANSLATIONS_RU[update_no_restart_needed]="Перезапуск не требуется - сервисы уже используют последние версии"
TRANSLATIONS_RU[update_cleaning_images]="Очистка неиспользуемых образов..."
TRANSLATIONS_RU[update_cleanup_complete]="Очистка завершена"
TRANSLATIONS_RU[update_cancelled]="Обновление отменено пользователем"
TRANSLATIONS_RU[update_recreate_panel_failed]="Не удалось пересоздать сервисы панели"
TRANSLATIONS_RU[update_recreate_subscription_failed]="Не удалось пересоздать сервисы страницы подписок"
TRANSLATIONS_RU[update_recreate_node_failed]="Не удалось пересоздать сервисы ноды"
TRANSLATIONS_RU[update_verifying_panel]="Проверяем, что контейнер панели остаётся запущенным (до 15 секунд)..."
TRANSLATIONS_RU[update_panel_not_running]="Контейнер панели не запущен после обновления"
TRANSLATIONS_RU[update_check_logs]="Проверьте логи: cd /opt/remnawave && docker compose logs -f remnawave"
TRANSLATIONS_RU[update_major_v3_title]="⚠️  Доступно мажорное обновление панели: 2.x → 3.x"
TRANSLATIONS_RU[update_major_v3_details]="• В этом релизе есть несовместимые изменения. Сделайте резервную копию базы данных и прочитайте changelog:"
TRANSLATIONS_RU[update_major_v3_confirm]="Обновить панель до версии 3.x?"
TRANSLATIONS_RU[update_node_v3_confirm]="Перед обновлением ноды до 3.x нужно обновить удалённую панель до 3.x и проверить её профили REALITY. Продолжить?"
TRANSLATIONS_RU[update_major_v3_skipped]="Остаёмся на панели 2.x, будут установлены только обновления 2.x"
TRANSLATIONS_RU[update_major_v3_done]="Конфигурация мигрирована на 3.x, резервная копия сохранена в"
TRANSLATIONS_RU[update_major_v3_new_secret]="В .env не найден JWT_AUTH_SECRET, сгенерирован новый APP_SECRET. Если страница подписок перестанет работать, пересоздайте API-токен."
TRANSLATIONS_RU[update_reality_fix_checking]="Проверка конфигураций REALITY..."
TRANSLATIONS_RU[update_reality_fix_title]="⚠️  В профилях REALITY не задан minClientVer"
TRANSLATIONS_RU[update_reality_fix_details]="• Новые версии Xray по умолчанию требуют клиент версии 26.3.27 или новее. Из-за этого mihomo, sing-box и старые клиенты Xray попадают в fallback. Параметр minClientVer=0.0.0 снимает ограничение."
TRANSLATIONS_RU[update_reality_fix_profiles]="Профили для обновления"
TRANSLATIONS_RU[update_reality_fix_confirm]="Добавить minClientVer=0.0.0 в эти профили?"
TRANSLATIONS_RU[update_reality_fix_skipped]="Профили не изменены"
TRANSLATIONS_RU[update_reality_fix_updating]="Обновление профиля"
TRANSLATIONS_RU[update_reality_fix_done]="Обновлено профилей"
TRANSLATIONS_RU[update_reality_fix_failed]="Не удалось обновить профиль"

TRANSLATIONS_RU[services_starting_containers]="Запуск контейнеров..."
TRANSLATIONS_RU[services_installation_stopped]="Установка остановлена"

TRANSLATIONS_RU[system_distro_not_supported]="Дистрибутив"
TRANSLATIONS_RU[system_dependencies_success]="Все зависимости установлены и настроены."
TRANSLATIONS_RU[system_created_directory]="Создана директория:"
TRANSLATIONS_RU[system_installation_cancelled]="Установка отменена. Возврат в главное меню."
TRANSLATIONS_RU[system_distro_not_supported]="Дистрибутив не поддерживается:"
TRANSLATIONS_RU[docker_already_installed]="Современная версия Docker уже установлена:"
TRANSLATIONS_RU[docker_check_failed]="Современная версия Docker не найдена. Выполняется полная (пере)установка."
TRANSLATIONS_RU[removing_old_docker]="Удаление старой или конфликтующей версии Docker..."
TRANSLATIONS_RU[old_docker_removed]="Старая версия Docker успешно удалена."
TRANSLATIONS_RU[deleting_docker_data]="ВНИМАНИЕ: Удаление всех существующих данных Docker (образы, контейнеры, тома)..."
TRANSLATIONS_RU[spinner_updating_apt_cache]="Обновление кэша пакетов (apt)..."
TRANSLATIONS_RU[spinner_installing_packages]="Установка необходимых пакетов:"
TRANSLATIONS_RU[packages_already_installed]="Необходимые пакеты уже установлены."
TRANSLATIONS_RU[installing_docker]="Установка Docker Engine..."
TRANSLATIONS_RU[docker_installed]="Docker Engine успешно установлен."
TRANSLATIONS_RU[apt_cache_update_failed]="Не удалось обновить кэш пакетов APT."
TRANSLATIONS_RU[package_install_failed]="Не удалось установить необходимые пакеты:"
TRANSLATIONS_RU[docker_gpg_key_download_failed]="Не удалось скачать GPG-ключ репозитория Docker."
TRANSLATIONS_RU[docker_repo_setup_failed]="Не удалось настроить APT-репозиторий Docker."
TRANSLATIONS_RU[docker_install_failed]="Не удалось установить пакеты Docker Engine."
TRANSLATIONS_RU[docker_service_start_failed]="Не удалось запустить службу Docker."
TRANSLATIONS_RU[docker_verify_failed]="Проверка установки Docker не прошла."
TRANSLATIONS_RU[spinner_starting_docker]="Запуск службы Docker..."
TRANSLATIONS_RU[spinner_docker_already_running]="Служба Docker уже запущена."
TRANSLATIONS_RU[spinner_adding_user_to_group]="Добавление текущего пользователя в группу 'docker'..."
TRANSLATIONS_RU[relogin_required]="Необходимо выйти из системы и войти снова, чтобы изменения вступили в силу."
TRANSLATIONS_RU[spinner_firewall_already_set]="Правила брандмауэра уже настроены."
TRANSLATIONS_RU[spinner_configuring_firewall]="Настройка брандмауэра (UFW)..."
TRANSLATIONS_RU[ufw_ports_opened]="Брандмауэр настроен. Открыты TCP порты:"
TRANSLATIONS_RU[spinner_auto_updates_already_set]="Автоматические обновления безопасности уже включены."
TRANSLATIONS_RU[spinner_setting_auto_updates]="Включение автоматических обновлений безопасности..."
TRANSLATIONS_RU[auto_updates_enabled]="Автоматические обновления безопасности включены."
TRANSLATIONS_RU[all_dependencies_installed]="Все зависимости и базовая настройка завершены."

TRANSLATIONS_RU[prompt_press_any_key]="Нажмите любую клавишу для продолжения..."

TRANSLATIONS_RU[spinner_generating_keys]="Генерация ключей x25519..."
TRANSLATIONS_RU[spinner_updating_xray]="Обновление конфигурации Xray..."
TRANSLATIONS_RU[spinner_registering_user]="Регистрация пользователя"
TRANSLATIONS_RU[spinner_getting_public_key]="Получение публичного ключа..."
TRANSLATIONS_RU[spinner_creating_node]="Создание ноды..."
TRANSLATIONS_RU[spinner_creating_config_profile]="Создание профиля конфигурации..."
TRANSLATIONS_RU[spinner_getting_config_profiles]="Получение профилей конфигурации..."
TRANSLATIONS_RU[spinner_deleting_config_profile]="Удаление профиля конфигурации по умолчанию..."
TRANSLATIONS_RU[spinner_getting_squads]="Получение списка сквадов..."
TRANSLATIONS_RU[spinner_updating_squad]="Обновление сквада с новым подключением..."
TRANSLATIONS_RU[spinner_creating_host]="Создание хоста..."
TRANSLATIONS_RU[spinner_creating_api_token]="Создание API токена для Subscription Page..."
TRANSLATIONS_RU[spinner_cleaning_services]="Очистка сервисов"
TRANSLATIONS_RU[spinner_force_removing]="Принудительное удаление контейнера"
TRANSLATIONS_RU[spinner_removing_directory]="Удаление директории"
TRANSLATIONS_RU[spinner_stopping_subscription]="Остановка контейнера remnawave-subscription-page"
TRANSLATIONS_RU[spinner_restarting_panel]="Перезапуск панели..."
TRANSLATIONS_RU[spinner_launching]="Запуск"
TRANSLATIONS_RU[spinner_updating_apt_cache]="Обновление кэша APT"
TRANSLATIONS_RU[spinner_installing_packages]="Установка пакетов:"
TRANSLATIONS_RU[spinner_starting_docker]="Запуск демона Docker"
TRANSLATIONS_RU[spinner_docker_already_running]="Демон Docker уже запущен"
TRANSLATIONS_RU[spinner_firewall_already_set]="Брандмауэр уже настроен"
TRANSLATIONS_RU[spinner_configuring_firewall]="Настройка брандмауэра"
TRANSLATIONS_RU[spinner_auto_updates_already_set]="Автообновления уже настроены"
TRANSLATIONS_RU[spinner_setting_auto_updates]="Настройка автообновлений"

TRANSLATIONS_RU[config_invalid_arguments]="Ошибка: неверное количество аргументов. Должно быть четное количество ключей и значений."
TRANSLATIONS_RU[config_env_download_failed]="Не удалось скачать шаблон .env:"
TRANSLATIONS_RU[config_domain_already_used]="Домен"
TRANSLATIONS_RU[config_domains_must_be_unique]="Каждый домен должен быть уникальным: домен панели, домен подписки и домен selfsteal должны быть разными."
TRANSLATIONS_RU[config_node_port_available]="Требуемый порт API ноды 2222 доступен"
TRANSLATIONS_RU[config_node_port_in_use]="Требуемый порт API ноды 2222 уже используется!"
TRANSLATIONS_RU[config_separate_installation_port_required]="Для отдельной установки панели и ноды порт"
TRANSLATIONS_RU[config_free_port_and_retry]="Пожалуйста, освободите порт"
TRANSLATIONS_RU[config_installation_cannot_continue]="Установка не может продолжиться с занятым портом"

TRANSLATIONS_RU[misc_qr_generation_failed]="Не удалось создать QR-код"

TRANSLATIONS_RU[network_error_port_number]="Ошибка: Порт должен быть числом."
TRANSLATIONS_RU[network_error_port_range]="Ошибка: Порт должен быть от 1 до 65535."
TRANSLATIONS_RU[network_using_default_port]="Используется порт по умолчанию:"
TRANSLATIONS_RU[network_port_in_use]="порт уже используется. Поиск доступного порта..."
TRANSLATIONS_RU[network_using_port]="Используется порт:"
TRANSLATIONS_RU[network_failed_find_port]="Не удалось найти доступный порт для"
TRANSLATIONS_RU[network_invalid_domain]="Неверный формат домена. Попробуйте снова."
TRANSLATIONS_RU[network_failed_determine_ip]="Не удалось определить IP-адрес домена или сервера."
TRANSLATIONS_RU[network_make_sure_domain]="Убедитесь, что домен"
TRANSLATIONS_RU[network_points_to_server]="правильно настроен и указывает на сервер"
TRANSLATIONS_RU[network_continue_despite_ip]="Продолжить с этим доменом, несмотря на невозможность проверить его IP-адрес?"
TRANSLATIONS_RU[network_domain_points_cloudflare]="Домен"
TRANSLATIONS_RU[network_points_cloudflare_ip]="указывает на IP Cloudflare"
TRANSLATIONS_RU[network_disable_cloudflare]="Отключите проксирование Cloudflare - проксирование домена selfsteal не разрешено."
TRANSLATIONS_RU[network_continue_despite_cloudflare]="Продолжить с этим доменом, несмотря на проблему с конфигурацией прокси Cloudflare?"
TRANSLATIONS_RU[network_domain_points_server]="Домен"
TRANSLATIONS_RU[network_points_this_server]="указывает на IP этого сервера"
TRANSLATIONS_RU[network_separate_installation_note]="Для отдельной установки домен selfsteal должен указывать на сервер ноды, а не на сервер панели."
TRANSLATIONS_RU[network_continue_despite_current_server]="Продолжить с этим доменом, несмотря на то, что он указывает на текущий сервер?"
TRANSLATIONS_RU[network_domain_points_different]="Домен"
TRANSLATIONS_RU[network_points_different_ip]="указывает на IP-адрес"
TRANSLATIONS_RU[network_differs_from_server]="который отличается от IP сервера"
TRANSLATIONS_RU[network_continue_despite_mismatch]="Продолжить с этим доменом, несмотря на несоответствие IP-адресов?"

TRANSLATIONS_RU[api_empty_server_response]="Пустой ответ сервера"
TRANSLATIONS_RU[api_registration_failed]="Регистрация не удалась: неизвестная ошибка"
TRANSLATIONS_RU[api_failed_get_public_key]="Ошибка: Не удалось получить публичный ключ."
TRANSLATIONS_RU[api_failed_extract_public_key]="Ошибка: Не удалось извлечь публичный ключ из ответа."
TRANSLATIONS_RU[api_empty_response_creating_node]="Ошибка: Пустой ответ от сервера при создании ноды."
TRANSLATIONS_RU[api_failed_create_node]="Ошибка: Не удалось создать ноду, ответ:"
TRANSLATIONS_RU[api_empty_response_creating_profile]="Ошибка: Пустой ответ от сервера при создании профиля конфигурации."
TRANSLATIONS_RU[api_failed_create_profile]="Ошибка: Не удалось создать профиль конфигурации."
TRANSLATIONS_RU[api_empty_response_getting_profiles]="Ошибка: Пустой ответ от сервера при получении профилей конфигурации."
TRANSLATIONS_RU[api_failed_delete_profile]="Ошибка: Не удалось удалить профиль конфигурации."
TRANSLATIONS_RU[api_empty_response_getting_squads]="Ошибка: Пустой ответ от сервера при получении сквадов."
TRANSLATIONS_RU[api_empty_response_updating_squad]="Ошибка: Пустой ответ от сервера при обновлении сквада."
TRANSLATIONS_RU[api_failed_update_squad]="Ошибка: Не удалось обновить сквад."
TRANSLATIONS_RU[api_empty_response_creating_host]="Ошибка: Пустой ответ от сервера при создании хоста."
TRANSLATIONS_RU[api_failed_create_host]="Ошибка: Не удалось создать хост."
TRANSLATIONS_RU[api_empty_response_creating_user]="Ошибка: Пустой ответ от сервера при создании пользователя."
TRANSLATIONS_RU[api_failed_create_user_status]="Ошибка: Не удалось создать пользователя. HTTP статус:"
TRANSLATIONS_RU[api_failed_create_user_format]="Ошибка: Не удалось создать пользователя, неверный формат ответа:"
TRANSLATIONS_RU[api_failed_register_user]="Не удалось зарегистрировать пользователя."
TRANSLATIONS_RU[api_failed_create_token]="Ошибка: Не удалось создать API токен для Subscription Page."
TRANSLATIONS_RU[api_failed_generate_keys]="Ошибка: Не удалось сгенерировать x25519-ключи через API панели."
TRANSLATIONS_RU[api_failed_extract_keys]="Ошибка: Не удалось извлечь x25519-ключи из ответа панели."
TRANSLATIONS_RU[api_request_body_was]="Тело запроса было:"
TRANSLATIONS_RU[api_response]="Ответ:"

TRANSLATIONS_RU[validation_value_min]="Значение должно быть не менее"
TRANSLATIONS_RU[validation_value_max]="Значение должно быть не более"
TRANSLATIONS_RU[validation_enter_numeric]="Пожалуйста, введите корректное числовое значение."
TRANSLATIONS_RU[validation_input_empty]="Ввод не может быть пустым. Пожалуйста, введите корректный домен или IP-адрес."
TRANSLATIONS_RU[validation_invalid_ip]="Неверный формат IP-адреса. IP должен быть в формате X.X.X.X, где X - число от 0 до 255."
TRANSLATIONS_RU[validation_invalid_domain]="Неверный формат доменного имени. Домен должен содержать хотя бы одну точку и не начинаться/заканчиваться точкой или тире."
TRANSLATIONS_RU[validation_use_only_letters]="Используйте только буквы, цифры, точки и тире."
TRANSLATIONS_RU[validation_invalid_domain_ip]="Неверный формат домена или IP-адреса."
TRANSLATIONS_RU[validation_domain_format]="Домен должен содержать хотя бы одну точку и не начинаться/заканчиваться точкой или тире."
TRANSLATIONS_RU[validation_ip_format]="IP-адрес должен быть в формате X.X.X.X, где X - число от 0 до 255."
TRANSLATIONS_RU[validation_max_attempts_default]="Превышено максимальное количество попыток. Используется значение по умолчанию:"
TRANSLATIONS_RU[validation_max_attempts_no_input]="Превышено максимальное количество попыток. Корректный ввод не предоставлен."
TRANSLATIONS_RU[validation_cannot_continue]="Установка не может продолжиться без корректного домена или IP-адреса."

TRANSLATIONS_RU[vless_failed_generate_keys]="Ошибка: Не удалось сгенерировать ключи."
TRANSLATIONS_RU[vless_empty_response_xray]="Ошибка: Пустой ответ от сервера при обновлении конфигурации Xray."
TRANSLATIONS_RU[vless_failed_update_xray]="Ошибка: Не удалось обновить конфигурацию Xray."

TRANSLATIONS_RU[node_port_2222_in_use]="Требуемый порт API ноды 2222 уже используется!"
TRANSLATIONS_RU[node_separate_port_2222]="Для отдельной установки ноды порт 2222 должен быть доступен."
TRANSLATIONS_RU[node_free_port_2222]="Пожалуйста, освободите порт 2222 и попробуйте снова."
TRANSLATIONS_RU[node_cannot_continue_2222]="Установка не может продолжиться с занятым портом 2222"
TRANSLATIONS_RU[node_enter_ssl_cert]="Введите Secret Key (секретный ключ из карточки ноды / окна создания ноды / скрипта установки панели) и нажмите Enter:"
TRANSLATIONS_RU[node_ssl_cert_valid]="✓ Формат Secret Key корректен"
TRANSLATIONS_RU[node_ssl_cert_invalid]="✗ Неверный формат Secret Key. Попробуйте снова."
TRANSLATIONS_RU[node_ssl_cert_expected]="Ожидаемый формат: eyJub2RlQ2VydFBldW0iOiIuLi4..."
TRANSLATIONS_RU[node_port_info]="• Порт ноды:"
TRANSLATIONS_RU[node_directory_info]="• Директория ноды:"
TRANSLATIONS_RU[node_logrotate_configured]="Настроена ротация логов в /var/log/remnanode (используется при включении файловых логов Xray)"

TRANSLATIONS_RU[container_error_provide_args]="Ошибка: укажите директорию и отображаемое имя"
TRANSLATIONS_RU[container_error_directory_not_found]="Ошибка: директория \"%s\" не найдена"
TRANSLATIONS_RU[container_error_compose_not_found]="Ошибка: docker-compose.yml не найден в \"%s\""
TRANSLATIONS_RU[container_error_docker_not_installed]="Ошибка: Docker не установлен или не находится в PATH"
TRANSLATIONS_RU[container_error_docker_not_running]="Ошибка: Демон Docker не запущен"
TRANSLATIONS_RU[container_rate_limit_error]="✖ Pull rate лимит Docker Hub при загрузке образов для \"%s\"."
TRANSLATIONS_RU[container_rate_limit_cause]="Причина: превышен pull rate лимит."
TRANSLATIONS_RU[container_rate_limit_solutions]="Возможные решения:"
TRANSLATIONS_RU[container_rate_limit_wait]="1. Подождите ~6 ч и повторите попытку"
TRANSLATIONS_RU[container_rate_limit_login]="2. docker login"
TRANSLATIONS_RU[container_rate_limit_vpn]="3. Используйте VPN / другой IP"
TRANSLATIONS_RU[container_rate_limit_mirror]="4. Настройте зеркало"
TRANSLATIONS_RU[container_success_up]="✔ \"%s\" запущен (сервисы: %s)."
TRANSLATIONS_RU[container_failed_start]="✖ \"%s\" не удалось запустить полностью."
TRANSLATIONS_RU[container_compose_output]="→ вывод docker compose:"
TRANSLATIONS_RU[container_problematic_services]="→ Статус проблемных сервисов:"

TRANSLATIONS_RU[exiting]="Выход."
TRANSLATIONS_RU[creating_user]="Создание пользователя:"
TRANSLATIONS_RU[please_wait]="Пожалуйста, подождите..."
TRANSLATIONS_RU[operation_completed]="Операция завершена."

TRANSLATIONS_RU[node_enter_selfsteal_domain]="Введите домен Selfsteal, например domain.example.com"
TRANSLATIONS_RU[node_enter_panel_ip]="Введите IP-адрес сервера панели (для настройки брандмауэра)"
TRANSLATIONS_RU[node_allow_connections]="Разрешение соединений с сервера панели на порт ноды 2222..."
TRANSLATIONS_RU[node_press_enter_return]="Нажмите Enter для возврата в главное меню..."

TRANSLATIONS_RU[vless_enter_node_host]="Введите IP-адрес или домен сервера ноды (если отличается от домена Selfsteal)"
TRANSLATIONS_RU[vless_public_key_required]="Secret Key (SECRET_KEY) - требуется для установки ноды:"
TRANSLATIONS_RU[vless_public_key_instruction]="Скопируйте этот Secret Key и вставьте его при установке ноды БЕЗ кавычек"

TRANSLATIONS_RU[container_name_remnawave_panel]="Панель Remnawave"
TRANSLATIONS_RU[container_name_subscription_page]="Страница подписки"
TRANSLATIONS_RU[container_name_remnawave_node]="Нода Remnawave"

TRANSLATIONS_RU[selfsteal_installation_stopped]="Установка остановлена"
TRANSLATIONS_RU[selfsteal_domain_info]="• Домен:"
TRANSLATIONS_RU[selfsteal_directory_info]="• Директория:"

TRANSLATIONS_RU[web_server_title]="Выберите веб-сервер:"
TRANSLATIONS_RU[web_server_angie_desc]="Встроенный ACME, страницы ошибок как у стокового nginx"
TRANSLATIONS_RU[web_server_caddy_desc]="Автоматический HTTPS, отклоняет TLS-рукопожатия без SNI (без default_sni + strict_sni_host on)"
TRANSLATIONS_RU[caddy_hash_password_failed]="Не удалось получить хеш пароля Basic Auth через Caddy"

TRANSLATIONS_RU[node_vless_mode_title]="Для какого VLESS настроить веб-сервер?"
TRANSLATIONS_RU[node_vless_mode_reality]="REALITY"
TRANSLATIONS_RU[node_vless_mode_reality_desc]="VLESS + REALITY на порту 443 с target 127.0.0.1:9443 (штатный self-steal с доменом или Traefik без домена)"
TRANSLATIONS_RU[node_reality_mode_title]="Выберите вариант установки REALITY:"
TRANSLATIONS_RU[node_reality_mode_selfsteal]="Штатный self-steal с доменом (Angie / Caddy)"
TRANSLATIONS_RU[node_reality_mode_selfsteal_desc]="Поднятие self-steal с сертификатом Let's Encrypt на 127.0.0.1:9443; отклоняет TLS без SNI (доступ только по точному домену)"
TRANSLATIONS_RU[node_reality_mode_traefik]="Без ввода домена — Traefik (TRAEFIK DEFAULT CERT)"
TRANSLATIONS_RU[node_reality_mode_traefik_desc]="Домен не требуется. Traefik отдаёт TLS 1.3 + HTTP/2 на 127.0.0.1:9443 с сертификатом TRAEFIK DEFAULT CERT; подключение по IP с пустым или случайным IP в SNI"
TRANSLATIONS_RU[node_reality_profile_title]="Inbound для профиля конфигурации в панели (VLESS REALITY self-steal, строгий SNI):"
TRANSLATIONS_RU[node_reality_profile_hint]="Веб-сервер отклоняет TLS без SNI (ssl_reject_handshake on / Caddy strict_sni_host on), отдаёт Akami Converter на / и HTTP 401 на путь spiderX."
TRANSLATIONS_RU[node_reality_profile_host]="В хосте панели укажите порт 443, security REALITY, flow xtls-rprx-vision и SNI:"
TRANSLATIONS_RU[node_reality_profile_spiderx]="Путь spiderX:"
TRANSLATIONS_RU[node_reality_traefik_profile_title]="Inbound для профиля конфигурации в панели (VLESS REALITY + Traefik без домена):"
TRANSLATIONS_RU[node_reality_traefik_profile_hint]="Traefik отдаёт TRAEFIK DEFAULT CERT на 127.0.0.1:9443 (HTTP 401 на spiderX, 404 на остальные пути). Стандартный Inbound с dest \"9443\" и serverNames: [\"\"] подходит без доп. изменений (рекомендуется minClientVer \"0.0.0\")."
TRANSLATIONS_RU[node_reality_traefik_host_title]="Настройки Host / Outbound VLESS (подключение по IP):"
TRANSLATIONS_RU[node_reality_traefik_sni_hint]="(любой случайный IP или пусто \"\" — TLS-клиент не отправляет SNI для IP-адреса)"
TRANSLATIONS_RU[traefik_cert_info]="• TLS-сертификат:"
TRANSLATIONS_RU[node_vless_mode_tls]="TLS"
TRANSLATIONS_RU[node_vless_mode_tls_desc]="Xray сам отдаёт TLS на порту 443 с сертификатом от веб-сервера и делает fallback в него на 127.0.0.1:9443 по обычному HTTP"
TRANSLATIONS_RU[node_vless_mode_xhttp]="XHTTP (REALITY)"
TRANSLATIONS_RU[node_vless_mode_xhttp_desc]="Веб-сервер отдаёт TLS + HTTP/2 на 127.0.0.1:9443 как target для REALITY, Xray принимает VLESS + XHTTP + REALITY на порту 443"
TRANSLATIONS_RU[node_vless_mode_xhttp_nginx]="XHTTP Direct (Nginx TLS)"
TRANSLATIONS_RU[node_vless_mode_xhttp_nginx_desc]="Nginx терминирует TLS 1.3 (X25519MLKEM768) + HTTP/2 на порту 443, отдаёт заглушку на / и проксирует XHTTP (stream-one) в Xray через Unix-сокет"
TRANSLATIONS_RU[node_tls_certificate_missing]="Без сертификата Xray не запустит inbound с TLS. Когда веб-сервер его выпустит, перезапустите ноду: cd /opt/remnanode && docker compose restart"
TRANSLATIONS_RU[node_tls_profile_title]="Inbound для профиля конфигурации в панели (VLESS TLS):"
TRANSLATIONS_RU[node_tls_profile_hint]="Пути указаны внутри контейнера remnanode, том с сертификатами уже подключён. Клиентов и flow добавьте в панели по необходимости."
TRANSLATIONS_RU[node_tls_profile_host]="В хосте панели укажите security TLS и SNI:"
TRANSLATIONS_RU[node_xhttp_profile_title]="Inbound для профиля конфигурации в панели (VLESS XHTTP + REALITY):"
TRANSLATIONS_RU[node_xhttp_profile_hint]="Xray слушает на порту 443 с REALITY и target 127.0.0.1:9443. Поле flow оставьте пустым, клиентов добавьте в панели."
TRANSLATIONS_RU[node_xhttp_profile_host]="В хосте панели укажите порт 443, security REALITY, ALPN h2, fingerprint chrome/firefox и SNI:"
TRANSLATIONS_RU[node_xhttp_profile_pbk]="Public Key (pbk):"
TRANSLATIONS_RU[node_xhttp_profile_sid]="Short ID (sid):"
TRANSLATIONS_RU[node_xhttp_profile_path]="Путь XHTTP:"
TRANSLATIONS_RU[node_xhttp_nginx_profile_title]="Inbound для профиля конфигурации в панели (VLESS XHTTP Direct за Nginx):"
TRANSLATIONS_RU[node_xhttp_nginx_profile_hint]="Xray слушает Unix-сокет /dev/shm/xray-xhttp.sock,0666 за reverse proxy Nginx TLS 1.3. Клиентов добавьте в панели."
TRANSLATIONS_RU[node_xhttp_nginx_tcp_note]="Примечание: если панель требует port > 0, замените listen/port на 127.0.0.1 / 10080, а в /opt/remnanode/selfsteal/conf.d/xhttp.conf в upstream xray_xhttp укажите server 127.0.0.1:10080;"
TRANSLATIONS_RU[node_xhttp_nginx_policy_title]="Рекомендуемый корневой блок policy в Config Profile Remnawave (экономия ОЗУ и согласованные таймауты):"
TRANSLATIONS_RU[node_xhttp_nginx_host_title]="Настройки Host в панели Remnawave:"
TRANSLATIONS_RU[node_xhttp_nginx_host_security_warn]="ВАЖНО: обязательно поставьте securityLayer = TLS (НЕ DEFAULT!), так как сам inbound работает за Nginx со security: none."
TRANSLATIONS_RU[node_xhttp_nginx_extra_title]="XHTTP Extra Params (вставьте в поле Host UI):"
TRANSLATIONS_RU[nginx_installing_certbot]="Установка certbot для сертификатов Let's Encrypt..."
TRANSLATIONS_RU[nginx_certbot_installed]="Certbot установлен"
TRANSLATIONS_RU[nginx_certbot_install_failed]="Не удалось установить certbot"
TRANSLATIONS_RU[nginx_config_test_failed]="Проверка конфигурации Nginx завершилась с ошибкой"
TRANSLATIONS_RU[nginx_certbot_retry_hint]="Проверьте DNS-записи и доступность порта 80, затем выпустите сертификат и включите HTTPS-конфиг:"
TRANSLATIONS_RU[nginx_certbot_retry_prompt]="Не удалось выпустить сертификат. Повторить попытку получения сертификата Let's Encrypt сейчас?"
TRANSLATIONS_RU[nginx_site_directory_info]="• Директория сайта-заглушки:"
TRANSLATIONS_RU[fallback_site_installing]="Загрузка fallback-сайта Akami Converter в /var/www/site..."
TRANSLATIONS_RU[fallback_site_installed]="Fallback-сайт установлен:"
TRANSLATIONS_RU[fallback_site_kept]="Существующий пользовательский сайт сохранён в:"
TRANSLATIONS_RU[fallback_site_download_failed]="Не удалось загрузить файлы fallback-сайта с GitHub; оставлена минимальная заглушка"
TRANSLATIONS_RU[xhttp_sysctl_prompt]="Применить sysctl-профиль (99-xhttp-sysctl.conf: BBR, буферы, tcp_mtu_probing)?"
TRANSLATIONS_RU[xhttp_sysctl_applied]="Профиль sysctl /etc/sysctl.d/99-xhttp-sysctl.conf применён"
TRANSLATIONS_RU[xhttp_sysctl_partial]="Профиль sysctl сохранён в /etc/sysctl.d/99-xhttp-sysctl.conf (часть параметров ядра может не поддерживаться на этой VPS)"
TRANSLATIONS_RU[xhttp_sysctl_skipped]="Применение sysctl пропущено (файл configs/99-xhttp-sysctl.conf доступен в репозитории)"

TRANSLATIONS_RU[waiting_for_web_server]="Ожидание готовности веб-сервера..."
TRANSLATIONS_RU[error_web_server_timeout]="Превышено время ожидания веб-сервера. Возможно, он не запустился."
TRANSLATIONS_RU[web_server_ready]="Веб-сервер готов"
TRANSLATIONS_RU[waiting_for_certificates]="Ожидание сертификатов Let's Encrypt..."
TRANSLATIONS_RU[certificates_ready]="Сертификаты выпущены, обновление автоматическое"
TRANSLATIONS_RU[certificates_timeout]="Сертификаты пока не выпущены:"
TRANSLATIONS_RU[certificates_timeout_hint]="Проверьте DNS-записи и доступность порта 80. Веб-сервер повторяет попытки сам. Логи:"

TRANSLATIONS_RU[warp_title]="Настройка WARP интеграции"
TRANSLATIONS_RU[warp_checking_installation]="Проверка установки панели..."
TRANSLATIONS_RU[warp_panel_not_found]="Установка панели не найдена"
TRANSLATIONS_RU[warp_panel_not_running]="Панель не запущена"
TRANSLATIONS_RU[warp_credentials_not_found]="Учетные данные панели не найдены"
TRANSLATIONS_RU[warp_terms_title]="Условия использования Cloudflare WARP"
TRANSLATIONS_RU[warp_terms_text]="Этот проект никак не связан с Cloudflare.\nПродолжая, вы соглашаетесь с Условиями использования Cloudflare:"
TRANSLATIONS_RU[warp_terms_url]="https://www.cloudflare.com/application/terms/"
TRANSLATIONS_RU[warp_terms_confirm]="Согласны ли вы с условиями и хотите продолжить?"
TRANSLATIONS_RU[warp_terms_declined]="WARP интеграция отменена"
TRANSLATIONS_RU[warp_downloading_wgcf]="Загрузка утилиты wgcf..."
TRANSLATIONS_RU[warp_installing_wgcf]="Установка wgcf..."
TRANSLATIONS_RU[warp_authenticating_panel]="Авторизация в панели..."
TRANSLATIONS_RU[warp_registering_account]="Регистрация WARP аккаунта..."
TRANSLATIONS_RU[warp_generating_config]="Генерация WireGuard конфигурации..."
TRANSLATIONS_RU[warp_getting_current_config]="Получение текущей конфигурации XRAY..."
TRANSLATIONS_RU[warp_updating_config]="Обновление конфигурации XRAY с WARP..."
TRANSLATIONS_RU[warp_success]="WARP интеграция успешно добавлена!"
TRANSLATIONS_RU[warp_success_details]="WARP outbound добавлен в вашу конфигурацию XRAY.\nВы можете добавить больше доменов в панели изменив Xray конфиг."
TRANSLATIONS_RU[warp_failed_download]="Не удалось загрузить wgcf"
TRANSLATIONS_RU[warp_failed_install]="Не удалось установить wgcf"
TRANSLATIONS_RU[warp_failed_register]="Не удалось зарегистрировать WARP аккаунт"
TRANSLATIONS_RU[warp_failed_generate]="Не удалось сгенерировать WireGuard конфигурацию"
TRANSLATIONS_RU[warp_failed_get_config]="Не удалось получить текущую конфигурацию XRAY"
TRANSLATIONS_RU[warp_failed_update_config]="Не удалось обновить конфигурацию XRAY"
TRANSLATIONS_RU[warp_failed_auth]="Не удалось авторизоваться в панели"
TRANSLATIONS_RU[warp_already_configured]="WARP уже настроен в XRAY"

TRANSLATIONS_RU[warp_docker_title]="Интеграция Docker WARP Native"
TRANSLATIONS_RU[warp_docker_subtitle]="GitHub: https://github.com/xxphantom/docker-warp-native"
TRANSLATIONS_RU[warp_docker_downloading]="Загрузка docker-compose.yml..."
TRANSLATIONS_RU[warp_docker_download_failed]="Не удалось загрузить docker-compose.yml"
TRANSLATIONS_RU[warp_docker_starting]="Запуск WARP контейнера..."
TRANSLATIONS_RU[warp_docker_start_failed]="Не удалось запустить WARP контейнер"
TRANSLATIONS_RU[warp_docker_logs]="Логи контейнера:"
TRANSLATIONS_RU[warp_docker_no_docker]="Docker не установлен"
TRANSLATIONS_RU[warp_docker_already_installed]="Docker WARP Native уже установлен"
TRANSLATIONS_RU[warp_docker_reinstall]="Хотите переустановить?"
TRANSLATIONS_RU[warp_docker_config_title]="Конфигурация WARP для XRAY"
TRANSLATIONS_RU[warp_docker_config_info]="Для использования WARP в конфигурации XRAY добавьте следующее:"
TRANSLATIONS_RU[warp_docker_outbound_title]="Конфигурация исходящего соединения"
TRANSLATIONS_RU[warp_docker_routing_title]="Пример правила маршрутизации"
TRANSLATIONS_RU[warp_docker_config_note]="Примечание: Замените 'example.com' на домены, которые хотите направить через WARP"
TRANSLATIONS_RU[warp_docker_success]="Docker WARP Native успешно установлен!"
TRANSLATIONS_RU[warp_docker_success_details]="Добавлен WARP outbound. ipinfo.io будет маршрутизироваться через WARP"
TRANSLATIONS_RU[warp_docker_profile_not_found]="Профиль не найден"
TRANSLATIONS_RU[warp_docker_updating_config_only]="Обновление только конфигурации (контейнер уже запущен)"
TRANSLATIONS_RU[warp_docker_config_added]="Конфигурация WARP добавлена в профиль:"
TRANSLATIONS_RU[warp_docker_outbound_added]="Добавлен исходящий канал"
TRANSLATIONS_RU[warp_docker_routing_added]="Добавлено правило маршрутизации"
TRANSLATIONS_RU[warp_docker_edit_domains]="Отредактируйте домены в панели для маршрутизации через WARP"
TRANSLATIONS_RU[warp_docker_config_updated]="Профиль обновлен с конфигурацией WARP"

TRANSLATIONS_RU[spinner_getting_nodes]="Получение списка нод..."
TRANSLATIONS_RU[api_empty_response_getting_nodes]="Пустой ответ при получении списка нод"
TRANSLATIONS_RU[warp_select_nodes_title]="Выберите ноды для интеграции WARP:"
TRANSLATIONS_RU[warp_all_nodes]="Все ноды"
TRANSLATIONS_RU[warp_node_local]="(локальная)"
TRANSLATIONS_RU[warp_no_nodes_found]="В панели не найдено ни одной ноды"
TRANSLATIONS_RU[warp_select_node_prompt]="Введите номер ноды: "
TRANSLATIONS_RU[warp_invalid_selection]="Неверный выбор"
TRANSLATIONS_RU[warp_panel_only_detected]="Обнаружена установка только панели"
TRANSLATIONS_RU[warp_node_only_detected]="Обнаружена установка только ноды"
TRANSLATIONS_RU[warp_installing_container_only]="Установка только Docker WARP контейнера..."
TRANSLATIONS_RU[warp_remote_nodes_warning]="Для удаленных нод необходимо запустить этот скрипт на каждом сервере ноды для установки Docker WARP"
TRANSLATIONS_RU[warp_docker_repo_link]="Репозиторий Docker WARP: https://github.com/xxphantom/docker-warp-native"
TRANSLATIONS_RU[warp_config_will_update]="Конфигурация Xray будет обновлена для выбранных нод"
TRANSLATIONS_RU[warp_manual_config_needed]="Необходимо обновить конфигурацию Xray вручную или запустить скрипт с доступом к панели"
TRANSLATIONS_RU[warp_container_installed_node_only]="Docker WARP контейнер установлен. Требуется обновление конфигурации панели."
TRANSLATIONS_RU[warp_single_local_node_detected]="Обнаружена локальная нода"
TRANSLATIONS_RU[warp_single_remote_node_detected]="Обнаружена удаленная нода"
TRANSLATIONS_RU[warp_found_profiles]="Найдено уникальных профилей"
TRANSLATIONS_RU[warp_profile_updated]="Профиль обновлен для нод"
TRANSLATIONS_RU[warp_affected_nodes_profiles]="Затронутые ноды и профили"
TRANSLATIONS_RU[warp_nodes]="Ноды"
TRANSLATIONS_RU[warp_profile]="профиль"
TRANSLATIONS_RU[warp_nodes_lowercase]="ноды"

TRANSLATIONS_RU[main_menu_panel_access]="Аварийный доступ к панели (порт 8443)"
TRANSLATIONS_RU[panel_access_menu_title]="Аварийный доступ к панели (порт 8443)"
TRANSLATIONS_RU[panel_access_open]="Включить аварийный доступ"
TRANSLATIONS_RU[panel_access_close]="Выключить аварийный доступ"
TRANSLATIONS_RU[panel_access_port_opened]="Аварийный доступ успешно включён"
TRANSLATIONS_RU[panel_access_port_closed]="Аварийный доступ успешно выключён"
TRANSLATIONS_RU[panel_access_link]="Ссылка для доступа к панели:"
TRANSLATIONS_RU[panel_access_warning]="ВНИМАНИЕ: Не забудьте выключить аварийный доступ после использования!"
TRANSLATIONS_RU[panel_access_already_open]="Аварийный доступ уже включён"
TRANSLATIONS_RU[panel_access_already_closed]="Аварийный доступ уже выключён"
TRANSLATIONS_RU[panel_access_enabling]="Включение аварийного доступа..."
TRANSLATIONS_RU[panel_access_disabling]="Выключение аварийного доступа..."
TRANSLATIONS_RU[panel_access_dir_not_found]="Директория панели не найдена. Сначала установите панель."
TRANSLATIONS_RU[panel_access_back]="Вернуться в главное меню"


# Including module: system.sh


set -euo pipefail
IFS=$'\n\t'

install_dependencies() {
    local extra_deps=("$@")

    # --- 1. Определяем дистрибутив ---
    if ! command -v lsb_release &>/dev/null; then
        show_info "Installing lsb-release..."
        sudo apt-get update -qq || {
            show_error "$(t apt_cache_update_failed)"
            return 1
        }
        sudo apt-get install -y --no-install-recommends lsb-release || {
            show_error "$(t package_install_failed) lsb-release"
            return 1
        }
    fi
    local distro
    distro=$(lsb_release -si | tr '[:upper:]' '[:lower:]')
    local codename
    codename=$(lsb_release -cs)
    if [[ "$distro" != "ubuntu" && "$distro" != "debian" ]]; then
        show_error "$(t system_distro_not_supported) $distro"
        exit 1
    fi

    local docker_ready=false
    if command -v docker &>/dev/null && docker info &>/dev/null && docker compose version &>/dev/null; then
        show_success "$(t docker_already_installed) $(docker --version)"
        docker_ready=true
    fi

    if ! $docker_ready; then
        show_info "$(t removing_old_docker)"

        local bad_pkgs=(
            docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc
            docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
        )
        sudo apt-get remove -y --purge "${bad_pkgs[@]}" || true
        sudo apt-get autoremove -y || true
        sudo rm -f /etc/apt/sources.list.d/docker.list

        show_success "$(t old_docker_removed)"
    fi

    local base_deps=(ca-certificates curl gnupg jq make dnsutils ufw unattended-upgrades lsb-release coreutils logrotate)
    for pkg in "${extra_deps[@]}"; do
        [[ " ${base_deps[*]} " != *" $pkg "* ]] && base_deps+=("$pkg")
    done

    show_info "$(t spinner_updating_apt_cache)"
    sudo apt-get update || {
        show_error "$(t apt_cache_update_failed)"
        return 1
    }

    local missing=()
    for pkg in "${base_deps[@]}"; do
        dpkg -s "$pkg" &>/dev/null || missing+=("$pkg")
    done

    if ((${#missing[@]})); then
        local missing_str="${missing[*]}"
        show_info "$(t spinner_installing_packages) $missing_str"
        sudo DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get -y install --no-install-recommends "${missing[@]}" || {
            show_error "$(t package_install_failed) $missing_str"
            return 1
        }
        show_success "$(t spinner_installing_packages) $missing_str"
    else
        show_info "$(t packages_already_installed)"
    fi

    if ! $docker_ready; then
        show_info "$(t installing_docker)"
        sudo install -m 0755 -d /etc/apt/keyrings || {
            show_error "$(t docker_repo_setup_failed)"
            return 1
        }

        local docker_gpg_tmp
        docker_gpg_tmp=$(mktemp) || {
            show_error "$(t docker_repo_setup_failed)"
            return 1
        }
        if ! curl -fsSL "https://download.docker.com/linux/${distro}/gpg" -o "$docker_gpg_tmp"; then
            rm -f "$docker_gpg_tmp"
            show_error "$(t docker_gpg_key_download_failed)"
            return 1
        fi
        if ! sudo gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg "$docker_gpg_tmp"; then
            rm -f "$docker_gpg_tmp"
            show_error "$(t docker_repo_setup_failed)"
            return 1
        fi
        rm -f "$docker_gpg_tmp"
        sudo chmod a+r /etc/apt/keyrings/docker.gpg || {
            show_error "$(t docker_repo_setup_failed)"
            return 1
        }

        if ! echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/${distro} ${codename} stable" | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null; then
            show_error "$(t docker_repo_setup_failed)"
            return 1
        fi

        show_info "$(t spinner_updating_apt_cache)"
        sudo apt-get update || {
            show_error "$(t apt_cache_update_failed)"
            return 1
        }

        local docker_pkgs=(docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin)
        show_info "$(t spinner_installing_packages) ${docker_pkgs[*]}"
        sudo DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get -y install "${docker_pkgs[@]}" || {
            show_error "$(t docker_install_failed)"
            return 1
        }
        show_success "$(t docker_installed)"
    fi

    if ! systemctl is-active --quiet docker; then
        sudo systemctl enable --now docker >/dev/null 2>&1 &
        local docker_start_pid=$!
        spinner "$docker_start_pid" "$(t spinner_starting_docker)"
        if ! wait "$docker_start_pid"; then
            show_error "$(t docker_service_start_failed)"
            return 1
        fi
    else
        (sleep 0.2) &
        spinner $! "$(t spinner_docker_already_running)"
    fi

    if ! command -v docker &>/dev/null || ! docker compose version &>/dev/null || ! docker info &>/dev/null; then
        show_error "$(t docker_verify_failed)"
        return 1
    fi

    if dpkg -s ufw &>/dev/null; then
        local ssh_port=$(grep -Ei '^\s*Port\s+' /etc/ssh/sshd_config | awk '{print $2}' | head -1)
        ssh_port=${ssh_port:-22}

        # Check if UFW is active and properly configured
        if ufw status | head -1 | grep -q "Status: active" &&
           ufw status | grep -qw "${ssh_port}/tcp" &&
           ufw status | grep -qw "443/tcp" &&
           ufw status | grep -qw "80/tcp"; then
            (sleep 0.2) &
            spinner $! "$(t spinner_firewall_already_set)"
        else
            (
                sudo ufw --force reset
                sudo ufw default deny incoming
                sudo ufw allow "${ssh_port}/tcp"
                sudo ufw allow 80/tcp
                sudo ufw allow 443/tcp
                sudo ufw --force enable
            ) >/dev/null 2>&1 &
            spinner $! "$(t spinner_configuring_firewall)"
            show_success "$(t ufw_ports_opened) ${ssh_port},80,443"
        fi
    fi

    if dpkg -s unattended-upgrades &>/dev/null; then
        if systemctl is-enabled --quiet unattended-upgrades && systemctl is-active --quiet unattended-upgrades; then
            (sleep 0.2) &
            spinner $! "$(t spinner_auto_updates_already_set)"
        else
            (
                echo unattended-upgrades unattended-upgrades/enable_auto_updates boolean true | sudo debconf-set-selections
                sudo dpkg-reconfigure -f noninteractive unattended-upgrades 2>/dev/null || true
                sudo sed -i '/^Unattended-Upgrade::SyslogEnable/ d' /etc/apt/apt.conf.d/50unattended-upgrades
                echo 'Unattended-Upgrade::SyslogEnable "true";' | sudo tee -a /etc/apt/apt.conf.d/50unattended-upgrades >/dev/null
                sudo systemctl restart unattended-upgrades || true
            ) >/dev/null 2>&1 &
            spinner $! "$(t spinner_setting_auto_updates)"
            show_success "$(t auto_updates_enabled)"
        fi
    fi

    show_success "$(t all_dependencies_installed)"
}

create_dir() {
    local dir_path="$1"
    if [ ! -d "$dir_path" ]; then
        mkdir -p "$dir_path"
        show_info "$(t system_created_directory) $dir_path"
    fi
}

setup_node_log_rotation() {
    mkdir -p /var/log/remnanode

    cat >/etc/logrotate.d/remnanode <<'EOF'
/var/log/remnanode/*.log {
    size 50M
    rotate 5
    compress
    missingok
    notifempty
    copytruncate
}
EOF

    show_info "$(t node_logrotate_configured)"
}

prepare_installation() {
    local extra_deps=("$@")
    clear_screen
    if ! install_dependencies "${extra_deps[@]}"; then
        return 1
    fi

    if ! remove_previous_installation; then
        show_info "$(t system_installation_cancelled)"
        return 1
    fi

    mkdir -p "$REMNAWAVE_DIR"
    cd "$REMNAWAVE_DIR"
    return 0
}

prepare_node_installation() {
    local extra_deps=("$@")
    clear_screen
    if ! install_dependencies "${extra_deps[@]}"; then
        return 1
    fi

    if ! remove_previous_installation; then
        show_info "$(t system_installation_cancelled)"
        return 1
    fi

    mkdir -p "$REMNANODE_DIR"
    cd "$REMNANODE_DIR"
    return 0
}

# Including module: containers.sh


get_subscription_page_dir() {
    if [ -f "$SUBSCRIPTION_PAGE_DIR/docker-compose.yml" ]; then
        echo "$SUBSCRIPTION_PAGE_DIR"
    elif [ -f "$LEGACY_SUBSCRIPTION_PAGE_DIR/docker-compose.yml" ]; then
        echo "$LEGACY_SUBSCRIPTION_PAGE_DIR"
    else
        echo "$SUBSCRIPTION_PAGE_DIR"
    fi
}

get_node_dir() {
    if [ -f "$REMNANODE_DIR/docker-compose.yml" ]; then
        echo "$REMNANODE_DIR"
    elif [ -f "$LOCAL_REMNANODE_DIR/docker-compose.yml" ]; then
        echo "$LOCAL_REMNANODE_DIR"
    else
        echo "$REMNANODE_DIR"
    fi
}

wait_for_web_server() {
    local max_wait=${1:-30}
    local port=${2:-$SELFSTEAL_PORT}
    local elapsed=0

    show_info "$(t waiting_for_web_server) ($(web_server_title))" "$ORANGE"

    until (exec 3<>"/dev/tcp/127.0.0.1/$port") 2>/dev/null; do
        if [ $elapsed -ge $max_wait ]; then
            show_error "$(t error_web_server_timeout)"
            return 1
        fi
        sleep 1
        elapsed=$((elapsed + 1))
    done

    show_success "$(t web_server_ready)"
    return 0
}

remove_previous_installation() {
    local from_menu=${1:-false}

    # Check if any installation directory exists (panel or node-only)
    if [ -d "$REMNAWAVE_DIR" ] || [ -d "$REMNANODE_DIR" ]; then
        # Show warning and request confirmation (keep as is)
        if [ "$from_menu" = true ]; then
            show_warning "$(t removal_installation_detected)"
            if [ "$KEEP_WEB_SERVER_DATA" = "true" ]; then
                echo -e "${BOLD_GREEN}$(t removal_keep_web_server_data)${NC}"
            fi
            if ! prompt_yes_no "$(t removal_confirm_delete)" "$ORANGE"; then
                return 1
            fi
        else
            show_warning "$(t removal_previous_detected)"
            if [ "$KEEP_WEB_SERVER_DATA" = "true" ]; then
                echo -e "${BOLD_GREEN}$(t removal_keep_web_server_data)${NC}"
            fi
            if ! prompt_yes_no "$(t removal_confirm_continue)" "$ORANGE"; then
                return 1
            fi
        fi

        # Array of compose files to process
        local compose_configs=(
            "$REMNAWAVE_DIR/angie/docker-compose.yml"
            "$REMNAWAVE_DIR/caddy/docker-compose.yml"
            "$LOCAL_REMNANODE_DIR/docker-compose.yml"
            "$SUBSCRIPTION_PAGE_DIR/docker-compose.yml"
            "$LEGACY_SUBSCRIPTION_PAGE_DIR/docker-compose.yml" # Old path - for backward compatibility
            "$REMNAWAVE_DIR/docker-compose.yml"
            "$REMNANODE_DIR/docker-compose.yml"
            "$SELFSTEAL_DIR/docker-compose.yml"
            "$REMNAWAVE_DIR/panel/docker-compose.yml" # Old path - for backward compatibility
            "$REMNANODE_DIR/node/docker-compose.yml"  # Old path - for backward compatibility
        )

        # Process each compose file
        for compose_file in "${compose_configs[@]}"; do
            if [ -f "$compose_file" ]; then
                local dir_path=$(dirname "$compose_file")
                local compose_cmd="docker compose down"
                
                # Check if this is the web server and we should keep its certificates
                if [[ "$dir_path" == "$REMNAWAVE_DIR/angie" || "$dir_path" == "$REMNAWAVE_DIR/caddy" || "$dir_path" == "$SELFSTEAL_DIR" ]] && [ "$KEEP_WEB_SERVER_DATA" = "true" ]; then
                    # Don't remove volumes for the web server
                    compose_cmd="$compose_cmd --rmi local --remove-orphans"
                else
                    # Remove volumes for everything else (or for the web server if not keeping data)
                    compose_cmd="$compose_cmd -v --rmi local --remove-orphans"
                fi
                
                cd "$dir_path" && eval "$compose_cmd" >/dev/null 2>&1 &
                spinner $! "$(t spinner_cleaning_services) $(basename "$dir_path")"
            fi
        done

        # Force cleanup of remaining containers (if any)
        local containers=("remnawave-subscription-page" "remnawave" "remnawave-db" "remnawave-redis" "remnanode" "angie-remnawave" "angie-selfsteal" "caddy-remnawave" "remnawave-caddy" "caddy-selfsteal" "nginx-selfsteal" "traefik-selfsteal")
        for container in "${containers[@]}"; do
            if docker ps -a --format '{{.Names}}' | grep -q "^$container$"; then
                docker stop "$container" >/dev/null 2>&1 && docker rm "$container" >/dev/null 2>&1 &
                spinner $! "$(t spinner_force_removing) $container"
            fi
        done

        # Remove directories
        if [ -d "$REMNAWAVE_DIR" ]; then
            rm -rf "$REMNAWAVE_DIR" >/dev/null 2>&1 &
            spinner $! "$(t spinner_removing_directory) $REMNAWAVE_DIR"
        fi
        if [ -d "$REMNANODE_DIR" ]; then
            rm -rf "$REMNANODE_DIR" >/dev/null 2>&1 &
            spinner $! "$(t spinner_removing_directory) $REMNANODE_DIR"
        fi

        # Show result
        if [ "$from_menu" = true ]; then
            show_success "$(t removal_complete_success)"
            read
        else
            show_success "$(t removal_previous_success)"
        fi
    else
        if [ "$from_menu" = true ]; then
            echo
            show_info "$(t removal_no_installation)"
            echo -e "${BOLD_GREEN}$(t prompt_press_any_key)${NC}"
            read
        fi
    fi
}

restart_panel() {
    local no_wait=${1:-false} # Optional parameter to skip waiting for user input
    echo ''
    # Check for panel directory
    if [ ! -d /opt/remnawave ]; then
        show_error "$(t restart_panel_dir_not_found)"
        show_error "$(t restart_install_panel_first)"
    else
        # Check for docker-compose.yml in panel directory
        if [ ! -f /opt/remnawave/docker-compose.yml ]; then
            show_error "$(t restart_compose_not_found)"
            show_error "$(t restart_installation_corrupted)"
        else
            # Variable to track subscription page directory existence
            local sub_page_dir=$(get_subscription_page_dir)
            SUBSCRIPTION_PAGE_EXISTS=false

            # Check for subscription page directory
            if [ -f "$sub_page_dir/docker-compose.yml" ]; then
                SUBSCRIPTION_PAGE_EXISTS=true
            fi

            # Stop subscription page if it exists
            if [ "$SUBSCRIPTION_PAGE_EXISTS" = true ]; then
                cd "$sub_page_dir" && docker compose down >/dev/null 2>&1 &
                spinner $! "$(t spinner_stopping_subscription)"
            fi

            # Stop panel
            cd /opt/remnawave && docker compose down >/dev/null 2>&1 &
            spinner $! "$(t spinner_restarting_panel)"

            # Start panel with error handling
            show_info "$(t restart_starting_panel)" "$ORANGE"
            if ! start_container "/opt/remnawave" "Remnawave Panel"; then
                return 1
            fi

            # Start subscription page if it exists
            if [ "$SUBSCRIPTION_PAGE_EXISTS" = true ]; then
                show_info "$(t restart_starting_subscription)" "$ORANGE"
                if ! start_container "$sub_page_dir" "Subscription Page"; then
                    return 1
                fi
            fi

            show_success "$(t restart_success)"
        fi
    fi
    if [ "$no_wait" != "true" ]; then
        echo -e "${BOLD_GREEN}$(t prompt_enter_to_continue)${NC}"
        read
    fi
}

start_container() {
    local compose_dir="$1" display_name="$2"
    local max_wait=20 poll=1 tmp_log compose_file
    tmp_log=$(mktemp /tmp/docker-stack-XXXX.log)

    if [[ -z "$compose_dir" || -z "$display_name" ]]; then
        printf "${BOLD_RED}$(t container_error_provide_args)${NC}\n" >&2
        return 2
    fi
    if [[ ! -d "$compose_dir" ]]; then
        printf "${BOLD_RED}$(t container_error_directory_not_found)${NC}\n" "$compose_dir" >&2
        return 2
    fi
    if [[ -f "$compose_dir/docker-compose.yml" ]]; then
        compose_file="$compose_dir/docker-compose.yml"
    elif [[ -f "$compose_dir/docker-compose.yaml" ]]; then
        compose_file="$compose_dir/docker-compose.yaml"
    else
        printf "${BOLD_RED}$(t container_error_compose_not_found)${NC}\n" "$compose_dir" >&2
        return 2
    fi
    if ! command -v docker >/dev/null 2>&1; then
        printf "${BOLD_RED}$(t container_error_docker_not_installed)${NC}\n" >&2
        return 2
    fi
    if ! docker info >/dev/null 2>&1; then
        printf "${BOLD_RED}$(t container_error_docker_not_running)${NC}\n" >&2
        return 2
    fi

    (docker compose -f "$compose_file" up -d --force-recreate --remove-orphans) \
        >"$tmp_log" 2>&1 &
    spinner $! "$(t spinner_launching) $display_name"
    wait $!

    local output
    output=$(<"$tmp_log")

    if echo "$output" | grep -qiE 'toomanyrequests.*rate limit'; then
        printf "${BOLD_RED}$(t container_rate_limit_error)${NC}\n" "$display_name" >&2
        printf "${BOLD_YELLOW}$(t container_rate_limit_cause)${NC}\n" >&2
        echo -e "${ORANGE}$(t container_rate_limit_solutions)${NC}" >&2
        echo -e "${GREEN}$(t container_rate_limit_wait)${NC}" >&2
        echo -e "${GREEN}$(t container_rate_limit_login)${NC}" >&2
        echo -e "${GREEN}$(t container_rate_limit_vpn)${NC}" >&2
        echo -e "${GREEN}$(t container_rate_limit_mirror)${NC}\n" >&2
        rm -f "$tmp_log"
        return 1
    fi

    mapfile -t services < <(docker compose -f "$compose_file" config --services)

    # A crashing container is briefly "running" after each restart, so require two
    # consecutive good polls; stable=1 at the deadline still gets its confirming poll
    local all_ok=true elapsed=0 stable=0
    while [[ $elapsed -lt $max_wait || $stable -eq 1 ]]; do
        all_ok=true
        for svc in "${services[@]}"; do
            cid=$(docker compose -f "$compose_file" ps -q "$svc")
            state=$(docker inspect -f '{{.State.Status}}' "$cid" 2>/dev/null)
            if [[ "$state" != "running" ]]; then
                all_ok=false
                break
            fi
        done
        if $all_ok; then
            stable=$((stable + 1))
            [[ $stable -ge 2 ]] && break
        else
            stable=0
        fi
        sleep $poll
        ((elapsed += poll))
    done

    if $all_ok && [[ $stable -ge 2 ]]; then
        printf "${BOLD_GREEN}$(t container_success_up)${NC}\n" \
            "$display_name" "$(
                IFS=,
                echo "${services[*]}"
            )"
        echo
        rm -f "$tmp_log"
        return 0
    fi

    printf "${BOLD_RED}$(t container_failed_start)${NC}\n" "$display_name" >&2
    printf "${BOLD_RED}$(t container_compose_output)${NC}\n" >&2
    cat "$tmp_log" >&2
    printf "\n${BOLD_RED}$(t container_problematic_services)${NC}\n" >&2
    docker compose -f "$compose_file" ps >&2
    rm -f "$tmp_log"
    return 1
}

create_makefile() {
    local directory="$1"
    cat >"$directory/Makefile" <<'EOF'
.PHONY: start stop restart logs

start:
	docker compose up -d && docker compose logs -f -t
stop:
	docker compose down
restart:
	docker compose down && docker compose up -d
logs:
	docker compose logs -f -t
EOF
}

start_panel() {
    echo
    show_info "$(t services_starting_containers)" "$BOLD_GREEN"

    if ! start_container "$REMNAWAVE_DIR" "Remnawave/backend"; then
        show_info "$(t services_installation_stopped)" "$BOLD_RED"
        exit 1
    fi
}

start_subscription_page() {
    if ! start_container "$SUBSCRIPTION_PAGE_DIR" "Subscription page"; then
        show_info "$(t services_installation_stopped)" "$BOLD_RED"
        exit 1
    fi
}

# Including module: display.sh


clear_screen() {
    clear
}

draw_section_header() {
    local title="$1"
    local width=${2:-50}

    echo -e "${BOLD_RED}\033[1m┌$(printf '─%.0s' $(seq 1 $width))┐\033[0m${NC}"

    # Centring title
    local padding_left=$(((width - ${#title}) / 2))
    local padding_right=$((width - padding_left - ${#title}))
    echo -e "${BOLD_RED}\033[1m│$(printf ' %.0s' $(seq 1 $padding_left))$title$(printf ' %.0s' $(seq 1 $padding_right))│\033[0m${NC}"

    echo -e "${BOLD_RED}\033[1m└$(printf '─%.0s' $(seq 1 $width))┘\033[0m${NC}"
    echo
}

draw_menu_options() {
    local options=("$@")
    local idx=1

    for option in "${options[@]}"; do
        echo -e "${ORANGE}$idx. $option${NC}"
        ((idx++))
    done
    echo
}

show_success() {
    local message="$1"
    local output_fd="${2:-1}" # Default to stdout (1)
    echo -e "${BOLD_GREEN}✓ ${message}${NC}" >&$output_fd
    echo >&$output_fd
}

show_error() {
    local message="$1"
    local output_fd="${2:-2}" # Default to stderr (2)
    echo -e "${BOLD_RED}✗ ${message}${NC}" >&$output_fd
    echo >&$output_fd
}

show_warning() {
    local message="$1"
    local output_fd="${2:-2}" # Default to stderr (2)
    echo -e "${BOLD_YELLOW}⚠  ${message}${NC}" >&$output_fd
    echo >&$output_fd
}

show_info() {
    local message="$1"
    local color="${2:-$ORANGE}"
    local output_fd="${3:-2}" # Default to stderr (2)
    echo -e "${color}${message}${NC}" >&$output_fd
    echo >&$output_fd
}

draw_separator() {
    local width=${1:-50}
    local char=${2:-"-"}

    printf "%s\n" "$(printf "$char%.0s" $(seq 1 $width))"
}

show_progress() {
    local message="$1"
    local progress_char=${2:-"."}
    local count=${3:-3}

    echo -ne "${message}"
    for ((i = 0; i < count; i++)); do
        echo -ne "${progress_char}"
        sleep 0.5
    done
    echo
}

draw_info_row() {
    local label="$1"
    local value="$2"
    local label_color="${3:-$ORANGE}"
    local value_color="${4:-$GREEN}"
    local width=${5:-50}

    local label_display="${label_color}${label}:${NC}"
    local value_display="${value_color}${value}${NC}"

    echo -e "${label_display} ${value_display}"
}

center_text() {
    local text="$1"
    local width=${2:-$(tput cols)}
    local padding_left=$(((width - ${#text}) / 2))

    printf "%${padding_left}s%s\n" "" "$text"
}

draw_completion_message() {
    local title="$1"
    local message="$2"
    local width=${3:-70}

    draw_separator "$width" "="
    center_text "$title" "$width"
    echo
    echo -e "$message"
    draw_separator "$width" "="
}

spinner() {
    local pid=$1
    local text=$2
    local spinstr='⣷⣯⣟⡿⢿⣻⣽⣾'
    local text_code="$BOLD_GREEN"
    local bg_code=""
    local effect_code="\033[1m"
    local delay=0.12
    local reset_code="$NC"

    printf "${effect_code}${text_code}${bg_code}%s${reset_code}" "$text" >/dev/tty

    while kill -0 "$pid" 2>/dev/null; do
        for ((i = 0; i < ${#spinstr}; i++)); do
            printf "\r${effect_code}${text_code}${bg_code}[%s] %s${reset_code}" "$(echo -n "${spinstr:$i:1}")" "$text" >/dev/tty
            sleep $delay
        done
    done

    printf "\r\033[K" >/dev/tty
}

# Including module: input.sh


prompt_input() {
    local prompt_text="$1"
    local prompt_color="${2:-$GREEN}"

    echo -ne "${prompt_color}${prompt_text}${NC}" >&2
    read input_value
    echo >&2

    echo "$input_value"
}

prompt_password() {
    local prompt_text="$1"
    local prompt_color="${2:-$ORANGE}"

    echo -ne "${prompt_color}${prompt_text}${NC}" >&2
    stty -echo
    read password_value
    stty echo
    echo >&2

    echo "$password_value"
}

prompt_yes_no() {
    local prompt_text="$1"
    local prompt_color="${2:-$GREEN}"
    local default="${3:-}"

    local prompt_suffix="$(t prompt_yes_no_suffix)"
    [ -n "$default" ] && prompt_suffix="$(t prompt_yes_no_default_suffix)$default]: "

    while true; do
        echo -ne "${prompt_color}${prompt_text}${prompt_suffix}${NC}" >&2

        while read -t 0.1; do read -n 1; done

        read answer
        echo >&2

        answer=$(echo "$answer" | tr '[:upper:]' '[:lower:]')

        [ -z "$answer" ] && answer="$default"

        if [ "$answer" = "y" ] || [ "$answer" = "yes" ]; then
            return 0
        elif [ "$answer" = "n" ] || [ "$answer" = "no" ]; then
            return 1
        else
            echo -e "${BOLD_RED}$(t error_enter_yn)${NC}" >&2
            echo ''
        fi
    done
}

prompt_menu_option() {
    local prompt_text="$1"
    local prompt_color="${2:-$GREEN}"
    local min="${3:-1}"
    local max="$4"

    local selected_option
    while true; do
        echo -ne "${prompt_color}${prompt_text} (${min}-${max}): ${NC}" >&2
        read selected_option
        echo >&2

        # Validation of selection
        if [[ "$selected_option" =~ ^[0-9]+$ ]] &&
            [ "$selected_option" -ge "$min" ] &&
            [ "$selected_option" -le "$max" ]; then
            break
        else
            echo -e "${BOLD_RED}$(t error_enter_number_between) ${min} and ${max}.${NC}" >&2
        fi
    done

    echo "$selected_option"
}

validate_password_strength() {
    local password="$1"
    local min_length=${2:-8}

    local length=${#password}

    # Check length
    if [ "$length" -lt "$min_length" ]; then
        echo "$(t password_min_length) $min_length $(t password_min_length_suffix)"
        return 1
    fi

    # Check for digits
    if ! [[ "$password" =~ [0-9] ]]; then
        echo "$(t password_need_digit)"
        return 1
    fi

    # Check for lowercase letters
    if ! [[ "$password" =~ [a-z] ]]; then
        echo "$(t password_need_lowercase)"
        return 1
    fi

    # Check for uppercase letters
    if ! [[ "$password" =~ [A-Z] ]]; then
        echo "$(t password_need_uppercase)"
        return 1
    fi

    # Password passed all checks
    return 0
}

prompt_secure_password() {
    local prompt_text="$1"
    local confirm_text="${2:-$(t auth_confirm_password)}"
    local min_length=${3:-8}

    local password1 password2 error_message

    while true; do
        # Request password
        password1=$(prompt_password "$prompt_text")

        # Check password strength
        error_message=$(validate_password_strength "$password1" "$min_length")
        if [ $? -ne 0 ]; then
            echo -e "${BOLD_RED}${error_message} $(t password_try_again)${NC}" >&2
            continue
        fi

        # Request password confirmation
        password2=$(prompt_password "$confirm_text")

        # Check password match
        if [ "$password1" = "$password2" ]; then
            break
        else
            echo -e "${BOLD_RED}$(t error_passwords_no_match)${NC}" >&2
        fi
    done

    echo "$password1"
}

# Including module: network.sh


validate_port() {
    local port="$1"

    # Check if port is a number
    if ! [[ "$port" =~ ^[0-9]+$ ]]; then
        echo -e "${BOLD_RED}$(t network_error_port_number)${NC}" >&2
        return 1
    fi

    # Check port range
    if [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
        echo -e "${BOLD_RED}$(t network_error_port_range)${NC}" >&2
        return 1
    fi

    echo "$port"
}

is_port_available() {
    local port="$1"

    # Check if port is in use
    if ss -tuln | grep -q ":$port "; then
        return 1 # Port is in use
    else
        return 0 # Port is available
    fi
}

find_available_port() {
    local start_port="$1"
    local max_attempts=100
    local current_port="$start_port"

    for ((i = 0; i < max_attempts; i++)); do
        if is_port_available "$current_port"; then
            echo "$current_port"
            return 0
        fi
        ((current_port++))
    done

    return 1 # No available port found
}

is_ip_in_cidrs() {
    local ip="$1"
    shift
    local cidrs=("$@")

    # Helper function to convert IP (format x.x.x.x) to 32-bit number
    function ip2dec() {
        local a b c d
        IFS=. read -r a b c d <<<"$1"
        echo $(((a << 24) + (b << 16) + (c << 8) + d))
    }

    # Function to check if IP is in CIDR
    function in_cidr() {
        local ip_dec mask base_ip cidr_ip cidr_mask
        ip_dec=$(ip2dec "$1")
        base_ip="${2%/*}"
        mask="${2#*/}"

        cidr_ip=$(ip2dec "$base_ip")
        cidr_mask=$((0xFFFFFFFF << (32 - mask) & 0xFFFFFFFF))

        # Если (ip_dec & cidr_mask) == (cidr_ip & cidr_mask), IP попадает в диапазон
        if (((ip_dec & cidr_mask) == (cidr_ip & cidr_mask))); then
            return 0
        else
            return 1
        fi
    }

    # Check IP against all ranges; if it matches at least one, return 0
    for range in "${cidrs[@]}"; do
        if in_cidr "$ip" "$range"; then
            return 0
        fi
    done

    return 1
}

get_available_port() {
    local default_port="$1"
    local port_name="$2" # For display purposes only

    # Validate the default port
    local port=$(validate_port "$default_port")

    # Check if port is available
    if is_port_available "$port"; then
        show_info "$(t network_using_default_port) $port_name port: $port"
        echo "$port"
        return 0
    else
        # Find next available port
        show_info "Default $port_name $(t network_port_in_use)"
        local available_port=$(find_available_port "$((port + 1))")

        if [ $? -eq 0 ]; then
            show_info "$(t network_using_port) $port_name port: $available_port"
            echo "$available_port"
            return 0
        else
            show_error "$(t network_failed_find_port) $port_name!"
            # Return the default as fallback
            echo "$default_port"
            return 1
        fi
    fi
}

check_required_port() {
    local required_port="$1"

    # Validate the port
    local port=$(validate_port "$required_port")

    if is_port_available "$port"; then
        echo "$port"
        return 0
    else
        return 1
    fi
}

prompt_domain() {
    local prompt_text="$1"
    local prompt_color="${2:-$ORANGE}"
    local show_warning="${3:-true}"
    local allow_cf_proxy="${4:-true}"
    local expect_different_ip="${5:-false}" # For separate installation, domain should point to different server

    local domain
    while true; do
        echo -ne "${prompt_color}${prompt_text}: ${NC}" >&2
        read domain
        echo >&2

        # Base domain validation
        if ! [[ "$domain" =~ ^[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?)*$ ]]; then
            echo -e "${BOLD_RED}$(t network_invalid_domain)${NC}" >&2
            continue
        fi

        # Get domain's IP
        local domain_ip=""
        domain_ip=$(dig +short A "$domain" | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | head -n 1)

        # Get public IP of the current server
        local server_ip=""
        server_ip=$(curl -s -4 ifconfig.me || curl -s -4 api.ipify.org || curl -s -4 ipinfo.io/ip)

        # If unable to get IPs, warn and ask if user wants to continue
        if [ -z "$domain_ip" ] || [ -z "$server_ip" ]; then
            if [ "$show_warning" = true ]; then
                show_warning "$(t network_failed_determine_ip)" 2
                show_warning "$(t network_make_sure_domain) $domain $(t network_points_to_server) ($server_ip)." 2
                if prompt_yes_no "$(t network_continue_despite_ip)" "$ORANGE"; then
                    break
                else
                    continue
                fi
            fi
        fi

        # Load current Cloudflare ranges
        local cf_ranges
        cf_ranges=$(curl -s https://www.cloudflare.com/ips-v4) || true # if curl fails, variable remains empty

        # If loaded successfully, convert to array
        local cf_array=()
        if [ -n "$cf_ranges" ]; then
            # Convert received lines to array
            IFS=$'\n' read -r -d '' -a cf_array <<<"$cf_ranges"
        fi

        # Check if domain_ip is in Cloudflare ranges
        if [ ${#cf_array[@]} -gt 0 ] && is_ip_in_cidrs "$domain_ip" "${cf_array[@]}"; then
            # IP is Cloudflare
            if [ "$allow_cf_proxy" = true ]; then
                # Proxying allowed — all good
                break
            else
                # Proxying not allowed — warn
                if [ "$show_warning" = true ]; then
                    echo
                    show_warning "$(t network_domain_points_cloudflare) $domain $(t network_points_cloudflare_ip) ($domain_ip)." 2
                    show_warning "$(t network_disable_cloudflare)" 2
                    if prompt_yes_no "$(t network_continue_despite_cloudflare)" "$ORANGE"; then
                        break
                    else
                        continue
                    fi
                fi
            fi
        else
            # Check if domain IP matches server IP based on expectation
            if [ "$expect_different_ip" = "true" ]; then
                # For separate installation, domain should NOT point to current server
                if [ "$domain_ip" = "$server_ip" ]; then
                    if [ "$show_warning" = true ]; then
                        show_warning "$(t network_domain_points_server) $domain $(t network_points_this_server) ($server_ip)." 2
                        show_warning "$(t network_separate_installation_note)" 2
                        if prompt_yes_no "$(t network_continue_despite_current_server)" "$ORANGE"; then
                            break
                        else
                            continue
                        fi
                    fi
                else
                    # Domain points to different server - this is expected for separate installation
                    if [ "$show_warning" = true ]; then
                        :
                    fi
                    break
                fi
            else
                # Normal case: domain should point to current server
                if [ "$domain_ip" != "$server_ip" ]; then
                    if [ "$show_warning" = true ]; then
                        show_warning "$(t network_domain_points_different) $domain $(t network_points_different_ip) $domain_ip, $(t network_differs_from_server) ($server_ip)." 2
                        if prompt_yes_no "$(t network_continue_despite_mismatch)" "$ORANGE"; then
                            break
                        else
                            continue
                        fi
                    fi
                else
                    # Domain points to server IP - all good
                    break
                fi
            fi
        fi
    done

    echo "$domain"
    echo
}

allow_ufw_node_port_from_panel() {
    local panel_subnet=172.30.0.0/16
    ufw allow from "$panel_subnet" to any port $NODE_PORT proto tcp
    ufw reload
}

# Including module: crypto.sh


generate_secure_password() {
    local length="${1:-16}"
    local password=""
    local special_chars='!%^&*_+.,'
    local uppercase_chars='ABCDEFGHIJKLMNOPQRSTUVWXYZ'
    local lowercase_chars='abcdefghijklmnopqrstuvwxyz'
    local number_chars='0123456789'
    local alphanumeric_chars="${uppercase_chars}${lowercase_chars}${number_chars}"

    # Generate the initial password from letters and digits only
    if command -v openssl &>/dev/null; then
        password="$(openssl rand -base64 48 | tr -dc "$alphanumeric_chars" | head -c "$length")"
    else
        # If openssl is unavailable, fallback to /dev/urandom
        password="$(head -c 100 /dev/urandom | tr -dc "$alphanumeric_chars" | head -c "$length")"
    fi

    # Check for presence of each character type and add missing ones
    # If no uppercase character, add one
    if ! [[ "$password" =~ [$uppercase_chars] ]]; then
        local position=$((RANDOM % length))
        local one_uppercase="$(echo "$uppercase_chars" | fold -w1 | shuf | head -n1)"
        password="${password:0:$position}${one_uppercase}${password:$((position + 1))}"
    fi

    # If no lowercase character, add one
    if ! [[ "$password" =~ [$lowercase_chars] ]]; then
        local position=$((RANDOM % length))
        local one_lowercase="$(echo "$lowercase_chars" | fold -w1 | shuf | head -n1)"
        password="${password:0:$position}${one_lowercase}${password:$((position + 1))}"
    fi

    # If no digit, add one
    if ! [[ "$password" =~ [$number_chars] ]]; then
        local position=$((RANDOM % length))
        local one_number="$(echo "$number_chars" | fold -w1 | shuf | head -n1)"
        password="${password:0:$position}${one_number}${password:$((position + 1))}"
    fi

    # Add 1 to 3 special characters (depending on password length), but no more than 25% of password length
    local special_count=$((length / 4))
    special_count=$((special_count > 0 ? special_count : 1))
    special_count=$((special_count < 3 ? special_count : 3))

    for ((i = 0; i < special_count; i++)); do
        # Choose a random position, avoiding first and last character
        local position=$((RANDOM % (length - 2) + 1))
        local one_special="$(echo "$special_chars" | fold -w1 | shuf | head -n1)"
        password="${password:0:$position}${one_special}${password:$((position + 1))}"
    done

    echo "$password"
}

generate_readable_login() {
    local length="${1:-8}"
    local consonants=('b' 'c' 'd' 'f' 'g' 'h' 'j' 'k' 'l' 'm' 'n' 'p' 'r' 's' 't' 'v' 'w' 'x' 'z')
    local vowels=('a' 'e' 'i' 'o' 'u' 'y')
    local login=""
    local type="consonant"

    # Start with a consonant (easier to pronounce)
    while [ ${#login} -lt $length ]; do
        if [ "$type" = "consonant" ]; then
            # Add consonant
            login+=${consonants[$RANDOM % ${#consonants[@]}]}
            type="vowel"
        else
            # Add vowel
            login+=${vowels[$RANDOM % ${#vowels[@]}]}
            type="consonant"
        fi
    done

    # Add random number at the end (optional)
    local add_number=$((RANDOM % 2))
    if [ $add_number -eq 1 ]; then
        login+=$((RANDOM % 100))
    fi

    echo "$login"
}

generate_nonce() {
    local length="${1:-64}"
    local nonce=""
    local chars="abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

    while [ ${#nonce} -lt $length ]; do
        nonce+="${chars:$((RANDOM % ${#chars})):1}"
    done

    echo "$nonce"
}

generate_panel_access_secret() {
    PANEL_COOKIE_NAME=$(tr -dc 'a-z' </dev/urandom | head -c 12)
    PANEL_SECRET_KEY=$(openssl rand -hex 32 | tr -d '\n')
}

generate_secrets() {
    # 3.0.0 uses a single APP_SECRET; the JWT_* secrets remain for --panel-branch=2.x
    APP_SECRET=$(openssl rand -hex 32 | tr -d '\n')
    JWT_AUTH_SECRET=$(openssl rand -hex 32 | tr -d '\n')
    JWT_API_TOKENS_SECRET=$(openssl rand -hex 32 | tr -d '\n')
    DB_USER="remnawave_$(openssl rand -hex 4 | tr -d '\n')"
    # Hex only: the password is embedded in DATABASE_URL and must stay URI-safe
    DB_PASSWORD=$(openssl rand -hex 24 | tr -d '\n')
    DB_NAME="remnawave_db"
    METRICS_PASS=$(generate_secure_password 16)
    SUPERADMIN_USERNAME=$(generate_readable_login)
    SUPERADMIN_PASSWORD=$(generate_secure_password 28)
}

# Including module: http.sh


make_api_request() {
    local method=$1
    local url=$2
    local token=$3
    local panel_domain=$4
    local data=$5
    local cookie=${6:-""}

    # Extract only the host from the URL (X-Forwarded-For must not contain a port)
    local host_only=$(echo "${url#http://}" | cut -d'/' -f1 | cut -d':' -f1)

    local headers=(
        -H "Content-Type: application/json"
        -H "Host: $panel_domain"
        -H "X-Forwarded-For: $host_only"
        -H "X-Forwarded-Proto: https"
        -H "X-Remnawave-Client-type: browser"
    )

    if [ -n "$token" ]; then
        headers+=(-H "Authorization: Bearer $token")
    fi

    if [ -n "$cookie" ]; then
        headers+=(-H "Cookie: $cookie")
    fi

    if [ "$method" = "GET" ]; then
        curl -s -X "$method" "$url" "${headers[@]}"
    else
        if [ -n "$data" ]; then
            curl -s -X "$method" "$url" "${headers[@]}" -d "$data"
        else
            curl -s -X "$method" "$url" "${headers[@]}"
        fi
    fi
}

# Including module: remnawave-api.sh


register_user() {
    local panel_url="$1"
    local panel_domain="$2"
    local username="$3"
    local password="$4"
    local api_url="http://${panel_url}/api/auth/register"

    local reg_token=""
    local reg_error=""
    local response=""
    local max_wait=180

    local temp_result=$(mktemp)

    {
        local start_time=$(date +%s)
        local end_time=$((start_time + max_wait))

        while [ $(date +%s) -lt $end_time ]; do
            response=$(make_api_request "POST" "$api_url" "" "$panel_domain" "{\"username\":\"$username\",\"password\":\"$password\"}")
            if [ -z "$response" ]; then
                reg_error="$(t api_empty_server_response)"
            elif [[ "$response" == *"accessToken"* ]]; then
                reg_token=$(echo "$response" | jq -r '.response.accessToken')
                echo "$reg_token" >"$temp_result"
                exit 0
            else
                reg_error="$response"
            fi
            sleep 1
        done
        echo "${reg_error:-$(t api_registration_failed)}" >"$temp_result"
        exit 1
    } &

    local pid=$!

    spinner "$pid" "$(t spinner_registering_user) $username..."

    wait $pid
    local status=$?

    local result=$(cat "$temp_result")
    rm -f "$temp_result"

    echo "$result"
    return $status
}

get_public_key() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"

    local temp_file=$(mktemp)

    make_api_request "GET" "http://$panel_url/api/keygen" "$token" "$panel_domain" "" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_getting_public_key)"
    api_response=$(cat "$temp_file")
    rm -f "$temp_file"

    if [ -z "$api_response" ]; then
        echo -e "${BOLD_RED}$(t api_failed_get_public_key)${NC}"
        return 1
    fi

    # 2.9.0 renames the response field pubKey -> secretKey; support both
    local pubkey=$(echo "$api_response" | jq -r '.response.secretKey // .response.pubKey // empty')
    if [ -z "$pubkey" ]; then
        echo -e "${BOLD_RED}$(t api_failed_extract_public_key)${NC}"
        return 1
    fi

    # Return public key
    echo "$pubkey"
}

create_node() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    local node_host="$4"
    local node_port="$5"
    local profile_uuid="$6"
    local inbound_uuid="$7"

    local node_name="VLESS"
    local temp_file=$(mktemp)

    local new_node_data=$(
        cat <<EOF
{
    "name": "$node_name",
    "address": "$node_host",
    "port": $node_port,
    "configProfile": {
        "activeConfigProfileUuid": "$profile_uuid",
        "activeInbounds": [
            "$inbound_uuid"
        ]
    },
    "isTrafficTrackingActive": false,
    "trafficLimitBytes": 0,
    "notifyPercent": 0,
    "trafficResetDay": 31,
    "countryCode": "XX",
    "consumptionMultiplier": 1.0
}
EOF
    )

    make_api_request "POST" "http://$panel_url/api/nodes" "$token" "$panel_domain" "$new_node_data" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_creating_node)"
    node_response=$(cat "$temp_file")
    rm -f "$temp_file"

    if [ -z "$node_response" ]; then
        echo -e "${BOLD_RED}$(t api_empty_response_creating_node)${NC}"
        return 1
    fi

    if echo "$node_response" | jq -e '.response.uuid' >/dev/null; then
        return 0
    else
        echo -e "${BOLD_RED}$(t api_failed_create_node)${NC}"
        echo
        echo "$(t api_request_body_was)"
        echo "$new_node_data"
        echo
        echo "$(t api_response):"
        echo
        echo "$node_response"
        return 1
    fi
}

get_config_profiles() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    
    local temp_file=$(mktemp)
    
    make_api_request "GET" "http://$panel_url/api/config-profiles" "$token" "$panel_domain" "" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_getting_config_profiles)"
    profiles_response=$(cat "$temp_file")
    rm -f "$temp_file"
    
    if [ -z "$profiles_response" ]; then
        echo -e "${BOLD_RED}$(t api_empty_response_getting_profiles)${NC}"
        return 1
    fi
    
    echo "$profiles_response"
}

delete_config_profile() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    local profile_uuid="$4"
    
    local temp_file=$(mktemp)
    
    make_api_request "DELETE" "http://$panel_url/api/config-profiles/$profile_uuid" "$token" "$panel_domain" "" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_deleting_config_profile)"
    delete_response=$(cat "$temp_file")
    rm -f "$temp_file"
    
    # Check for successful deletion
    # Panel 3.0.0 answers 204 with an empty body, 2.x answered {"response":{"isDeleted":true}}
    if [ -z "$delete_response" ] || echo "$delete_response" | jq -e '.response.isDeleted == true' >/dev/null 2>&1; then
        return 0
    fi

    # Check if response indicates error
    if echo "$delete_response" | jq -e '.error // .errorCode // .message' >/dev/null 2>&1; then
        echo -e "${BOLD_RED}$(t api_failed_delete_profile)${NC}"
        echo
        echo "$(t api_response):"
        echo "$delete_response"
        return 1
    fi
    
    return 0
}

create_config_profile() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    local profile_name="$4"
    local xray_config="$5"
    
    local temp_file=$(mktemp)
    
    local profile_data=$(cat <<EOF
{
    "name": "$profile_name",
    "config": $xray_config
}
EOF
    )
    
    make_api_request "POST" "http://$panel_url/api/config-profiles" "$token" "$panel_domain" "$profile_data" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_creating_config_profile)"
    profile_response=$(cat "$temp_file")
    rm -f "$temp_file"
    
    if [ -z "$profile_response" ]; then
        echo -e "${BOLD_RED}$(t api_empty_response_creating_profile)${NC}"
        return 1
    fi
    
    if echo "$profile_response" | jq -e '.response.uuid' >/dev/null; then
        # Return profile UUID and inbound UUID as colon-separated string
        local profile_uuid=$(echo "$profile_response" | jq -r '.response.uuid')
        local inbound_uuid=$(echo "$profile_response" | jq -r '.response.inbounds[0].uuid')
        echo "$profile_uuid:$inbound_uuid"
        return 0
    else
        echo -e "${BOLD_RED}$(t api_failed_create_profile)${NC}"
        echo
        echo "$(t api_response):"
        echo "$profile_response"
        return 1
    fi
}

get_squads() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    
    local temp_file=$(mktemp)
    
    make_api_request "GET" "http://$panel_url/api/internal-squads" "$token" "$panel_domain" "" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_getting_squads)"
    squads_response=$(cat "$temp_file")
    rm -f "$temp_file"
    
    if [ -z "$squads_response" ]; then
        echo -e "${BOLD_RED}$(t api_empty_response_getting_squads)${NC}"
        return 1
    fi
    
    # Return the full response for processing
    echo "$squads_response"
}

update_squad() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    local squad_uuid="$4"
    local inbound_uuid="$5"
    
    local temp_file=$(mktemp)
    
    # First get current squad data
    local squad_response=$(get_squads "$panel_url" "$token" "$panel_domain")
    if [ -z "$squad_response" ] || ! echo "$squad_response" | jq -e '.response.internalSquads' >/dev/null; then
        echo -e "${BOLD_RED}$(t api_empty_response_getting_squads)${NC}"
        return 1
    fi
    
    # Extract existing inbounds for this squad
    local existing_inbounds=$(echo "$squad_response" | jq -r --arg uuid "$squad_uuid" '.response.internalSquads[] | select(.uuid == $uuid) | .inbounds[].uuid')
    if [ -z "$existing_inbounds" ]; then
        existing_inbounds="[]"
    else
        existing_inbounds=$(echo "$existing_inbounds" | jq -R . | jq -s .)
    fi
    
    # Create array with existing and new inbound
    local inbounds_array=$(jq -n --argjson existing "$existing_inbounds" --arg new "$inbound_uuid" '$existing + [$new] | unique')
    
    # Create request body
    local squad_data=$(jq -n --arg uuid "$squad_uuid" --argjson inbounds "$inbounds_array" '{
        uuid: $uuid,
        inbounds: $inbounds
    }')
    
    make_api_request "PATCH" "http://$panel_url/api/internal-squads" "$token" "$panel_domain" "$squad_data" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_updating_squad)"
    local update_response=$(cat "$temp_file")
    rm -f "$temp_file"
    
    if [ -z "$update_response" ]; then
        echo -e "${BOLD_RED}$(t api_empty_response_updating_squad)${NC}"
        return 1
    fi
    
    if echo "$update_response" | jq -e '.response.uuid' >/dev/null; then
        return 0
    else
        echo -e "${BOLD_RED}$(t api_failed_update_squad)${NC}"
        echo
        echo "$(t api_response):"
        echo "$update_response"
        return 1
    fi
}

get_nodes() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    
    local temp_file=$(mktemp)
    
    make_api_request "GET" "http://$panel_url/api/nodes" "$token" "$panel_domain" "" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_getting_nodes)"
    local response=$(cat "$temp_file")
    rm -f "$temp_file"
    
    if [ -z "$response" ]; then
        echo -e "${BOLD_RED}$(t api_empty_response_getting_nodes)${NC}"
        return 1
    fi
    
    echo "$response"
}

create_host() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    local profile_uuid="$4"
    local inbound_uuid="$5"
    local self_steal_domain="$6"

    local temp_file=$(mktemp)

    local host_data=$(
        cat <<EOF
{
    "inbound": {
        "configProfileUuid": "$profile_uuid",
        "configProfileInboundUuid": "$inbound_uuid"
    },
    "remark": "VLESS",
    "address": "$self_steal_domain",
    "port": 443,
    "path": "",
    "sni": "$self_steal_domain",
    "host": "",
    "alpn": null,
    "fingerprint": "chrome",
    "isDisabled": false,
    "securityLayer": "DEFAULT"
}
EOF
    )

    make_api_request "POST" "http://$panel_url/api/hosts" "$token" "$panel_domain" "$host_data" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_creating_host)..."
    host_response=$(cat "$temp_file")
    rm -f "$temp_file"

    if [ -z "$host_response" ]; then
        echo -e "${BOLD_RED}$(t api_empty_response_creating_host)${NC}"
        return 1
    fi

    if echo "$host_response" | jq -e '.response.uuid' >/dev/null; then
        return 0
    else
        echo -e "${BOLD_RED}$(t api_failed_create_host)${NC}"
        return 1
    fi
}

create_user() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    local username="$4"
    local squad_uuid="$5"

    local temp_file=$(mktemp)
    local temp_headers=$(mktemp)

    local user_data=$(
        cat <<EOF
{
    "username": "$username",
    "status": "ACTIVE",
    "trafficLimitBytes": 0,
    "trafficLimitStrategy": "NO_RESET",
    "activeInternalSquads": [
        "$squad_uuid"
    ],
    "expireAt": "2099-12-31T23:59:59.000Z",
    "description": "Default user created during installation",
    "hwidDeviceLimit": 0
}
EOF
    )

    # Make request with status code check
    {
        local host_only=$(echo "http://$panel_url/api/users" | sed 's|http://||' | cut -d'/' -f1 | cut -d':' -f1)

        local headers=(
            -H "Content-Type: application/json"
            -H "Host: $panel_domain"
            -H "X-Forwarded-For: $host_only"
            -H "X-Forwarded-Proto: https"
            -H "X-Remnawave-Client-type: browser"
            -H "Authorization: Bearer $token"
        )

        curl -s -w "%{http_code}" -X "POST" "http://$panel_url/api/users" "${headers[@]}" -d "$user_data" -D "$temp_headers" >"$temp_file"
    } &

    spinner $! "$(t creating_user) $username..."

    # Read response and status code
    local full_response=$(cat "$temp_file")
    local status_code="${full_response: -3}"   # Last 3 characters
    local user_response="${full_response%???}" # Everything except last 3 characters

    rm -f "$temp_file" "$temp_headers"

    if [ -z "$user_response" ]; then
        echo -e "${BOLD_RED}$(t api_empty_response_creating_user)${NC}"
        return 1
    fi

    # Check for 201 status code
    if [ "$status_code" != "201" ]; then
        echo -e "${BOLD_RED}$(t api_failed_create_user_status) $status_code${NC}"
        echo
        echo "$(t api_request_body_was)"
        echo "$user_data"
        echo
        echo "$(t api_response):"
        echo "$user_response"
        return 1
    fi

    # Panel 3.0.0 dropped the user uuid in favour of a numeric id and removed subscriptionUuid
    if echo "$user_response" | jq -e '.response.id // .response.uuid' >/dev/null; then
        # Extract user data and save to global variables
        USER_ID=$(echo "$user_response" | jq -r '.response.id // .response.uuid')
        USER_SHORT_UUID=$(echo "$user_response" | jq -r '.response.shortUuid')
        USER_VLESS_UUID=$(echo "$user_response" | jq -r '.response.vlessUuid')
        USER_TROJAN_PASSWORD=$(echo "$user_response" | jq -r '.response.trojanPassword')
        USER_SS_PASSWORD=$(echo "$user_response" | jq -r '.response.ssPassword')
        USER_SUBSCRIPTION_URL=$(echo "$user_response" | jq -r '.response.subscriptionUrl')

        return 0
    else
        echo -e "${BOLD_RED}$(t api_failed_create_user_format)${NC}"
        echo
        echo "$(t api_request_body_was)"
        echo "$user_data"
        echo
        echo "$(t api_response):"
        echo "$user_response"
        return 1
    fi
}

generate_x25519_keys_api() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    
    local temp_file=$(mktemp)
    
    make_api_request "GET" "http://$panel_url/api/system/tools/x25519/generate" "$token" "$panel_domain" "" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_generating_keys)"
    local api_response=$(cat "$temp_file")
    rm -f "$temp_file"
    
    if [ -z "$api_response" ]; then
        echo -e "${BOLD_RED}$(t api_failed_generate_keys)${NC}"
        return 1
    fi
    
    # Extract keys from response
    local private_key=$(echo "$api_response" | jq -r '.response.keypairs[0].privateKey')
    local public_key=$(echo "$api_response" | jq -r '.response.keypairs[0].publicKey')
    
    if [ -z "$private_key" ] || [ -z "$public_key" ] || [ "$private_key" = "null" ] || [ "$public_key" = "null" ]; then
        echo -e "${BOLD_RED}$(t api_failed_extract_keys)${NC}"
        return 1
    fi
    
    # Return keys via echo
    echo "$private_key:$public_key"
}

create_api_token() {
    local panel_url="$1"
    local token="$2"
    local panel_domain="$3"
    local token_name="${4:-subscription-page-token}"

    local temp_file=$(mktemp)
    local token_data='{"name":"'"$token_name"'","expiresInDays":3650}'

    make_api_request "POST" "http://$panel_url/api/tokens" "$token" "$panel_domain" "$token_data" >"$temp_file" 2>&1 &
    spinner $! "$(t spinner_creating_api_token)"
    local api_response=$(cat "$temp_file")
    rm -f "$temp_file"

    if [ -z "$api_response" ]; then
        echo -e "${BOLD_RED}$(t api_failed_create_token)${NC}"
        return 1
    fi

    if echo "$api_response" | jq -e '.response.token' >/dev/null 2>&1; then
        local api_token=$(echo "$api_response" | jq -r '.response.token')
        echo "$api_token"
        return 0
    else
        echo -e "${BOLD_RED}$(t api_failed_create_token): $(echo "$api_response" | jq -r '.message // "Unknown error"')${NC}"
        return 1
    fi
}

register_panel_user() {
    REG_TOKEN=$(register_user "127.0.0.1:3000" "$PANEL_DOMAIN" "$SUPERADMIN_USERNAME" "$SUPERADMIN_PASSWORD")

    if [ -z "$REG_TOKEN" ]; then
        show_error "$(t api_failed_register_user)"
        exit 1
    fi
}

# Including module: config.sh


update_file() {
    local env_file="$1"
    shift

    # Check for parameters
    if [ "$#" -eq 0 ] || [ $(($# % 2)) -ne 0 ]; then
        echo "$(t config_invalid_arguments)" >&2
        return 1
    fi

    # Convert arguments to key and value arrays
    local keys=()
    local values=()

    while [ "$#" -gt 0 ]; do
        keys+=("$1")
        values+=("$2")
        shift 2
    done

    # Create a temporary file
    local temp_file=$(mktemp)

    # Track which keys were found so missing ones are not silently dropped
    local found=()
    for i in "${!keys[@]}"; do
        found[$i]=false
    done

    # Process file line by line and replace needed lines
    while IFS= read -r line || [[ -n "$line" ]]; do
        local key_found=false
        for i in "${!keys[@]}"; do
            if [[ "$line" =~ ^${keys[$i]}= ]]; then
                echo "${keys[$i]}=${values[$i]}" >>"$temp_file"
                key_found=true
                found[$i]=true
                break
            fi
        done

        if [ "$key_found" = false ]; then
            echo "$line" >>"$temp_file"
        fi
    done <"$env_file"

    # Append keys that were absent from the template
    for i in "${!keys[@]}"; do
        if [ "${found[$i]}" = false ]; then
            echo "${keys[$i]}=${values[$i]}" >>"$temp_file"
        fi
    done

    # Replace original file
    mv "$temp_file" "$env_file"
}

build_telegram_notify_value() {
    local chat_id="$1"
    local thread_id="$2"

    if [ -n "$thread_id" ]; then
        echo "${chat_id}:${thread_id}"
    else
        echo "$chat_id"
    fi
}

collect_telegram_channel() {
    local chat_id_prompt="$1"
    local chat_id
    local thread_id

    chat_id=$(prompt_input "$chat_id_prompt" "$ORANGE")

    if prompt_yes_no "$(t telegram_use_topics)"; then
        thread_id=$(prompt_input "$(t telegram_thread_id)" "$ORANGE")
    else
        thread_id=""
    fi

    build_telegram_notify_value "$chat_id" "$thread_id"
}

reset_telegram_config() {
    IS_TELEGRAM_NOTIFICATIONS_ENABLED=false
    TELEGRAM_BOT_TOKEN=""
    TELEGRAM_NOTIFY_NODES=""
    TELEGRAM_NOTIFY_USERS=""
    TELEGRAM_NOTIFY_CRM=""
    TELEGRAM_NOTIFY_SERVICE=""
    TELEGRAM_NOTIFY_TBLOCKER=""
}

collect_telegram_config() {
    TELEGRAM_BOT_TOKEN=$(prompt_input "$(t telegram_bot_token)" "$ORANGE")

    if [ -z "$TELEGRAM_BOT_TOKEN" ]; then
        show_warning "$(t warning_telegram_token_empty)"
        reset_telegram_config
        return
    fi

    IS_TELEGRAM_NOTIFICATIONS_ENABLED=true

    TELEGRAM_NOTIFY_NODES=$(collect_telegram_channel "$(t telegram_nodes_chat_id)")

    # Ask about user notifications (optional)
    if prompt_yes_no "$(t telegram_enable_user_notifications)"; then
        TELEGRAM_NOTIFY_USERS=$(collect_telegram_channel "$(t telegram_users_chat_id)")
    else
        TELEGRAM_NOTIFY_USERS=""
    fi

    # Ask about CRM notifications (optional)
    if prompt_yes_no "$(t telegram_enable_crm_notifications)"; then
        TELEGRAM_NOTIFY_CRM=$(collect_telegram_channel "$(t telegram_crm_chat_id)")
    else
        TELEGRAM_NOTIFY_CRM=""
    fi

    # Ask about service notifications (optional)
    if prompt_yes_no "$(t telegram_enable_service_notifications)"; then
        TELEGRAM_NOTIFY_SERVICE=$(collect_telegram_channel "$(t telegram_service_chat_id)")
    else
        TELEGRAM_NOTIFY_SERVICE=""
    fi

    # Ask about TBLOCKER notifications (optional)
    if prompt_yes_no "$(t telegram_enable_tblocker_notifications)"; then
        TELEGRAM_NOTIFY_TBLOCKER=$(collect_telegram_channel "$(t telegram_tblocker_chat_id)")
    else
        TELEGRAM_NOTIFY_TBLOCKER=""
    fi
}

check_domain_uniqueness() {
    local new_domain="$1"
    local domain_type="$2"
    local existing_domains=("${@:3}")

    for existing_domain in "${existing_domains[@]}"; do
        if [ -n "$existing_domain" ] && [ "$new_domain" = "$existing_domain" ]; then
            show_error "$(t config_domain_already_used) '$new_domain'"
            show_error "$(t config_domains_must_be_unique)"
            return 1
        fi
    done
    return 0
}

collect_domain_config() {
    # First, collect panel domain
    PANEL_DOMAIN=$(prompt_domain "$(t domain_panel_prompt)")

    # Then collect subscription domain with uniqueness check
    while true; do
        SUB_DOMAIN=$(prompt_domain "$(t domain_subscription_prompt)")

        # Check that subscription domain is different from panel domain
        if check_domain_uniqueness "$SUB_DOMAIN" "subscription" "$PANEL_DOMAIN"; then
            break
        fi
        show_warning "$(t warning_enter_different_domain) subscription."
    done
}

collect_ports_all_in_one() {
    NODE_PORT=$(get_available_port "2222" "Node API")
}

collect_ports_separate_installation() {
    # Check Node API port 2222
    if NODE_PORT=$(check_required_port "2222"); then
        show_info "$(t config_node_port_available)"
    else
        show_error "$(t config_node_port_in_use)"
        show_error "$(t config_separate_installation_port_required) 2222."
        show_error "$(t config_free_port_and_retry) 2222."
        show_error "$(t config_installation_cannot_continue) 2222"
        return 1
    fi
}

setup_panel_environment() {
    # Download the environment template from the ref matching the panel version
    if ! curl -fsSL -o .env "$REMNAWAVE_ENV_SAMPLE_URL"; then
        show_error "$(t config_env_download_failed) $REMNAWAVE_ENV_SAMPLE_URL"
        return 1
    fi

    if [ ! -s .env ]; then
        show_error "$(t config_env_download_failed) $REMNAWAVE_ENV_SAMPLE_URL"
        return 1
    fi

    # APP_SECRET is always written (the panel rejects the sample's `change_me` default);
    # legacy JWT_* only when the downloaded template still declares them
    local secrets=("APP_SECRET" "$APP_SECRET")
    if grep -q '^JWT_AUTH_SECRET=' .env; then
        secrets+=("JWT_AUTH_SECRET" "$JWT_AUTH_SECRET")
    fi
    if grep -q '^JWT_API_TOKENS_SECRET=' .env; then
        secrets+=("JWT_API_TOKENS_SECRET" "$JWT_API_TOKENS_SECRET")
    fi

    # Update environment file
    update_file ".env" \
        "${secrets[@]}" \
        "IS_TELEGRAM_NOTIFICATIONS_ENABLED" "$IS_TELEGRAM_NOTIFICATIONS_ENABLED" \
        "TELEGRAM_BOT_TOKEN" "$TELEGRAM_BOT_TOKEN" \
        "TELEGRAM_NOTIFY_NODES" "$TELEGRAM_NOTIFY_NODES" \
        "TELEGRAM_NOTIFY_USERS" "$TELEGRAM_NOTIFY_USERS" \
        "TELEGRAM_NOTIFY_CRM" "$TELEGRAM_NOTIFY_CRM" \
        "TELEGRAM_NOTIFY_SERVICE" "$TELEGRAM_NOTIFY_SERVICE" \
        "TELEGRAM_NOTIFY_TBLOCKER" "$TELEGRAM_NOTIFY_TBLOCKER" \
        "SUB_PUBLIC_DOMAIN" "$SUB_DOMAIN" \
        "PANEL_DOMAIN" "$PANEL_DOMAIN" \
        "DATABASE_URL" "postgresql://$DB_USER:$DB_PASSWORD@remnawave-db:5432/$DB_NAME" \
        "POSTGRES_USER" "$DB_USER" \
        "POSTGRES_PASSWORD" "$DB_PASSWORD" \
        "POSTGRES_DB" "$DB_NAME" \
        "METRICS_PASS" "$METRICS_PASS" \
        "REDIS_SOCKET" "/var/run/valkey/valkey.sock"
}

setup_panel_docker_compose() {
    cat >>docker-compose.yml <<"EOF"
services:
  remnawave-db:
    image: postgres:18.4
    container_name: 'remnawave-db'
    hostname: remnawave-db
    restart: always
    shm_size: 512mb
    ulimits:
      nofile:
        soft: 1048576
        hard: 1048576
    env_file:
      - .env
    environment:
      - POSTGRES_USER=${POSTGRES_USER}
      - POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
      - POSTGRES_DB=${POSTGRES_DB}
      - TZ=UTC
    ports:
      - '127.0.0.1:6767:5432'
    volumes:
      - remnawave-db-data:/var/lib/postgresql
    networks:
      - remnawave-network
    healthcheck:
      test: ['CMD-SHELL', 'pg_isready -U $${POSTGRES_USER} -d $${POSTGRES_DB}']
      interval: 3s
      timeout: 10s
      retries: 3
    logging:
      driver: 'json-file'
      options:
        max-size: '100m'
        max-file: '5'

  remnawave:
    image: remnawave/backend:REMNAWAVE_BACKEND_TAG_PLACEHOLDER
    container_name: 'remnawave'
    hostname: remnawave
    restart: always
    ulimits:
      nofile:
        soft: 1048576
        hard: 1048576
    ports:
      - '127.0.0.1:3000:3000'
      - '127.0.0.1:3001:3001'
    env_file:
      - .env
    volumes:
      - valkey-socket:/var/run/valkey
    networks:
      - remnawave-network
    depends_on:
      remnawave-db:
        condition: service_healthy
      remnawave-redis:
        condition: service_healthy
    healthcheck:
      test: ['CMD-SHELL', 'curl -f http://localhost:3001/health']
      interval: 30s
      timeout: 5s
      retries: 3
      start_period: 30s
    logging:
      driver: 'json-file'
      options:
        max-size: '100m'
        max-file: '5'

  remnawave-redis:
    image: valkey/valkey:9-alpine
    container_name: remnawave-redis
    hostname: remnawave-redis
    restart: always
    ulimits:
      nofile:
        soft: 1048576
        hard: 1048576
    networks:
      - remnawave-network
    volumes:
      - valkey-socket:/var/run/valkey
    command: >
      valkey-server
      --save ""
      --appendonly no
      --maxmemory-policy noeviction
      --loglevel warning
      --unixsocket /var/run/valkey/valkey.sock
      --unixsocketperm 777
      --port 0
    healthcheck:
      test: ['CMD', 'valkey-cli', '-s', '/var/run/valkey/valkey.sock', 'ping']
      interval: 3s
      timeout: 3s
      retries: 3
    logging:
      driver: 'json-file'
      options:
        max-size: '100m'
        max-file: '5'

networks:
  remnawave-network:
    name: remnawave-network
    driver: bridge
    ipam:
      config:
        - subnet: 172.30.0.0/16
    external: false

volumes:
  remnawave-db-data:
    driver: local
    external: false
    name: remnawave-db-data
  valkey-socket:
    name: valkey-socket
    driver: local
    external: false
EOF

    # Replace Docker image tag placeholder with actual value
    sed -i "s/REMNAWAVE_BACKEND_TAG_PLACEHOLDER/$REMNAWAVE_BACKEND_TAG/g" docker-compose.yml
}

# Including module: validation.sh


validate_ip() {
    local input="$1"

    # Trim spaces
    input=$(echo "$input" | tr -d ' ')

    # If empty, fail
    if [ -z "$input" ]; then
        return 1
    fi

    # Check for IP pattern
    if [[ $input =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
        # Validate each octet is <= 255
        IFS='.' read -r -a octets <<<"$input"
        for octet in "${octets[@]}"; do
            if [ "$octet" -gt 255 ]; then
                return 1
            fi
        done
        echo "$input"
        return 0
    fi

    return 1
}

validate_domain_name() {
    local input="$1"
    local max_length="${2:-253}" # Maximum domain length by standard

    # Trim spaces
    input=$(echo "$input" | tr -d ' ')

    # If empty, fail
    if [ -z "$input" ]; then
        return 1
    fi

    # Check length
    if [ ${#input} -gt $max_length ]; then
        return 1
    fi

    # Domain pattern validation - must contain at least one dot and not start/end with dot or dash
    if [[ $input =~ ^[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?)+$ ]] &&
        [[ ! $input =~ \.\. ]]; then
        echo "$input"
        return 0
    fi

    return 1
}

validate_domain() {
    local input="$1"
    local max_length="${2:-253}"

    # Try as IP first
    local result=$(validate_ip "$input")
    if [ $? -eq 0 ]; then
        echo "$result"
        return 0
    fi

    # Try as domain name
    result=$(validate_domain_name "$input" "$max_length")
    if [ $? -eq 0 ]; then
        echo "$result"
        return 0
    fi

    return 1
}

prompt_number() {
    local prompt_text="$1"
    local prompt_color="${2:-$ORANGE}"
    local min="${3:-1}"
    local max="${4:-}"

    local number
    while true; do
        echo -ne "${prompt_color}${prompt_text}: ${NC}" >&2
        read number
        echo >&2

        # Number validation
        if [[ "$number" =~ ^[0-9]+$ ]]; then
            if [ -n "$min" ] && [ "$number" -lt "$min" ]; then
                echo -e "${BOLD_RED}$(t validation_value_min) ${min}.${NC}" >&2
                continue
            fi

            if [ -n "$max" ] && [ "$number" -gt "$max" ]; then
                echo -e "${BOLD_RED}$(t validation_value_max) ${max}.${NC}" >&2
                continue
            fi

            break
        else
            echo -e "${BOLD_RED}$(t validation_enter_numeric)${NC}" >&2
        fi
    done

    echo "$number"
}

validate_ssl_certificate() {
    local certificate="$1"

    # Check if certificate is empty
    if [ -z "$certificate" ]; then
        return 1
    fi

    # Check if it's valid base64
    if ! echo "$certificate" | base64 -d >/dev/null 2>&1; then
        return 1
    fi

    # Try to decode and check if it's valid JSON
    local decoded_json
    if ! decoded_json=$(echo "$certificate" | base64 -d 2>/dev/null); then
        return 1
    fi

    # Check if decoded content is valid JSON and contains required fields
    if ! echo "$decoded_json" | jq -e '.nodeCertPem and .nodeKeyPem and .caCertPem and .jwtPublicKey' >/dev/null 2>&1; then
        return 1
    fi

    return 0
}

simple_read_domain_or_ip() {
    local prompt="$1"
    local default_value="$2"
    local validation_type="${3:-both}" # Can be 'domain_only', 'ip_only', or 'both'
    local result=""
    local attempts=0
    local max_attempts=10
    while [ $attempts -lt $max_attempts ]; do
        if [ -n "$default_value" ]; then
            echo -ne "${ORANGE}${prompt} [$default_value]: ${NC}" >&2
        else
            echo -ne "${ORANGE}${prompt}: ${NC}" >&2
        fi
        read input
        echo >&2

        if [ -z "$input" ] && [ -n "$default_value" ]; then
            result="$default_value"
            break
        fi
        if [ -z "$input" ]; then
            echo -e "${BOLD_RED}$(t validation_input_empty)${NC}" >&2
            ((attempts++))
            continue
        fi
        if [ "$validation_type" = "ip_only" ]; then
            result=$(validate_ip "$input")
            local status=$?
            if [ $status -eq 0 ]; then
                break
            else
                echo -e "${BOLD_RED}$(t validation_invalid_ip)${NC}" >&2
            fi
        elif [ "$validation_type" = "domain_only" ]; then
            result=$(validate_domain_name "$input")
            local status=$?
            if [ $status -eq 0 ]; then
                break
            else
                echo -e "${BOLD_RED}$(t validation_invalid_domain)${NC}" >&2
                echo -e "${BOLD_RED}$(t validation_use_only_letters)${NC}" >&2
            fi
        else
            result=$(validate_domain "$input")
            local status=$?
            if [ $status -eq 0 ]; then
                break
            else
                echo -e "${BOLD_RED}$(t validation_invalid_domain_ip)${NC}" >&2
                echo -e "${BOLD_RED}$(t validation_domain_format)${NC}" >&2
                echo -e "${BOLD_RED}$(t validation_ip_format)${NC}" >&2
            fi
        fi
        ((attempts++))
    done
    if [ $attempts -eq $max_attempts ]; then
        if [ -n "$default_value" ]; then
            echo -e "${BOLD_RED}$(t validation_max_attempts_default) $default_value${NC}" >&2
            result="$default_value"
        else
            echo -e "${BOLD_RED}$(t validation_max_attempts_no_input)${NC}" >&2
            echo -e "${BOLD_RED}$(t validation_cannot_continue)${NC}" >&2
            return 1
        fi
    fi
    echo "$result"
}

# Including module: misc.sh


generate_qr_code() {
    local url="$1"
    local title="${2:-QR Code}"

    if [ -z "$url" ]; then
        return 1
    fi

    # Check if qrencode is available
    if command -v qrencode &>/dev/null; then
        echo -e "\033[1m$title:\033[0m"
        echo

        local qr_output=$(qrencode -t ANSIUTF8 "$url" 2>/dev/null)
        if [ $? -eq 0 ] && [ -n "$qr_output" ]; then
            echo "$qr_output" | while IFS= read -r line; do
                printf "    %s\n" "$line"
            done
        else
            echo "$(t misc_qr_generation_failed)"
        fi
        echo
    else
        :
    fi
}

# Including module: vless.sh


generate_vless_keys() {
  local panel_url="$1"
  local token="$2"
  local panel_domain="$3"
  
  # Try to generate keys using panel API first
  if [ -n "$panel_url" ] && [ -n "$token" ] && [ -n "$panel_domain" ]; then
    local api_keys=$(generate_x25519_keys_api "$panel_url" "$token" "$panel_domain")
    if [ $? -eq 0 ] && [ -n "$api_keys" ]; then
      echo "$api_keys"
      return 0
    fi
  fi
  
  # Fallback to Docker method if API fails or parameters not provided
  local temp_file=$(mktemp)

  # Generate x25519 keys using Docker
  docker run --rm ghcr.io/xtls/xray-core x25519 >"$temp_file" 2>&1 &
  spinner $! "$(t spinner_generating_keys)"
  keys=$(cat "$temp_file")

  local private_key=$(echo "$keys" | grep "PrivateKey:" | awk '{print $2}')
  local public_key=$(echo "$keys" | grep "Password:" | awk '{print $2}')
  rm -f "$temp_file"

  if [ -z "$private_key" ] || [ -z "$public_key" ]; then
    echo -e "${BOLD_RED}$(t vless_failed_generate_keys)${NC}"
    return 1
  fi

  # Return keys via echo
  echo "$private_key:$public_key"
}

generate_xray_config() {
  local config_file="$1"
  local self_steal_domain="$2"
  local fallback_target="$3"
  local private_key="$4"

  local short_id=$(openssl rand -hex 8)

  cat >"$config_file" <<EOL
{
  "log": {
    "loglevel": "warning"
  },
  "dns": {
    "servers": [
      {
        "address": "https://dns.google/dns-query",
        "skipFallback": false
      }
    ],
    "queryStrategy": "UseIPv4"
  },
  "inbounds": [
    {
      "tag": "VLESS",
      "port": 443,
      "protocol": "vless",
      "settings": {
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
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "target": "$fallback_target",
          "show": false,
          "xver": 0,
          "minClientVer": "0.0.0",
          "shortIds": [
            "$short_id"
          ],
          "privateKey": "$private_key",
          "serverNames": [
            "$self_steal_domain"
          ]
        }
      }
    }
  ],
  "outbounds": [
    {
      "tag": "DIRECT",
      "protocol": "freedom"
    },
    {
      "tag": "BLOCK",
      "protocol": "blackhole"
    }
  ],
  "routing": {
    "rules": [
      {
        "ip": [
          "geoip:private"
        ],
        "outboundTag": "BLOCK"
      },
      {
        "protocol": [
          "bittorrent"
        ],
        "outboundTag": "BLOCK"
      }
    ]
  }
}
EOL
}

update_xray_config() {
  local panel_url="$1"
  local token="$2"
  local panel_domain="$3"
  local config_file="$4"

  local temp_file=$(mktemp)
  local new_config=$(cat "$config_file")

  make_api_request "PUT" "http://$panel_url/api/xray" "$token" "$panel_domain" "$new_config" >"$temp_file" 2>&1 &
  spinner $! "$(t spinner_updating_xray)"
  local update_response=$(cat "$temp_file")
  rm -f "$temp_file"

  if [ -z "$update_response" ]; then
    echo -e "${BOLD_RED}$(t vless_empty_response_xray)${NC}"
    return 1
  fi

  if echo "$update_response" | jq -e '.response.config' >/dev/null; then
    return 0
  else
    echo -e "${BOLD_RED}$(t vless_failed_update_xray)${NC}"
    return 1
  fi
}

# Including module: fallback-site.sh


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

# Including module: angie.sh



write_angie_base_config() {
    local dir="$1"

    mkdir -p "$dir/conf.d" "$dir/snippets"

    cat >"$dir/angie.conf" <<'EOF'
load_module modules/ngx_http_headers_more_filter_module.so;

user angie;
worker_processes auto;
worker_rlimit_nofile 65536;
error_log /var/log/angie/error.log notice;
pid /run/angie/angie.pid;

events {
    worker_connections 4096;
}

http {
    include /etc/angie/mime.types;
    default_type application/octet-stream;

    # URIs may carry panel secrets and subscription identifiers
    access_log off;

    server_tokens off;
    more_set_headers "Server: nginx";

    server_names_hash_bucket_size 64;

    sendfile on;
    tcp_nopush on;
    keepalive_timeout 65;
    client_max_body_size 100m;

    open_file_cache max=64 inactive=300s;
    open_file_cache_valid 60s;
    open_file_cache_min_uses 1;
    open_file_cache_errors on;

    # Serve pre-compressed .gz static assets with zero runtime CPU; low level for dynamic APIs
    gzip on;
    gzip_static on;
    gzip_vary on;
    gzip_proxied any;
    gzip_comp_level 2;
    gzip_min_length 1024;
    gzip_types application/javascript application/json application/manifest+json application/xml application/wasm
        font/eot font/otf font/ttf image/svg+xml text/css text/javascript text/plain text/xml;

    # Used by the ACME clients to resolve the CA
    resolver conf ipv6=off;

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ecdh_curve X25519:prime256v1:secp384r1;
    ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 1d;
    ssl_session_tickets off;

    map $http_upgrade $connection_upgrade {
        default upgrade;
        ""      close;
    }

    include /etc/angie/conf.d/*.conf;
}
EOF

    # A fixed path would answer 404 where every other path answers 401 or 403,
    # which would identify servers set up by this public installer
    local error_prefix="/.$(openssl rand -hex 8)"

    write_angie_error_responses "$dir" "$error_prefix"
    write_angie_site_snippets "$dir" "$error_prefix"
}

angie_stock_page() {
    local title="$1 $2"
    printf '%s' "<html>\r\n<head><title>$title</title></head>\r\n<body>\r\n<center><h1>$title</h1></center>\r\n<hr><center>nginx</center>\r\n</body>\r\n</html>\r\n"
}

write_angie_error_responses() {
    local file="$1/snippets/errors.conf"
    local error_prefix="$2"
    local page code reason

    : >"$file"
    for page in "400:Bad Request" "401:Authorization Required" "403:Forbidden" \
        "404:Not Found" "405:Not Allowed" "413:Request Entity Too Large" \
        "414:Request-URI Too Large" "500:Internal Server Error" "502:Bad Gateway" \
        "503:Service Temporarily Unavailable" "504:Gateway Time-out"; do
        code="${page%%:*}"
        reason="${page#*:}"
        cat >>"$file" <<EOF
error_page $code $error_prefix/$code;
location = $error_prefix/$code {
    internal;
    default_type text/html;
    return $code "$(angie_stock_page "$code" "$reason")";
}
EOF
    done

    # Oversized headers and TLS client errors, including plain HTTP sent to an HTTPS port
    echo "error_page 494 495 496 497 =400 $error_prefix/400;" >>"$file"
}

write_angie_site_snippets() {
    local dir="$1"
    local error_prefix="$2"

    # "return 301" would add a stock page, and "return" cannot set both this status and
    # a custom body. The status comes from error_page, it overrides the one set by "return".
    cat >"$dir/snippets/redirect.conf" <<EOF
error_page 418 =301 $error_prefix/301;
location = $error_prefix/301 {
    internal;
    default_type text/html;
    more_set_headers "Location: https://\$host\$request_uri";
    return 200 "$(angie_stock_page 301 "Moved Permanently")";
}

location / {
    return 418;
}
EOF

    cat >"$dir/snippets/proxy.conf" <<'EOF'
proxy_http_version 1.1;
proxy_read_timeout 300s;
proxy_set_header Host $host;
proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection $connection_upgrade;
proxy_set_header X-Real-IP $remote_addr;
proxy_set_header X-Forwarded-For $remote_addr;
proxy_set_header X-Forwarded-Proto $scheme;
proxy_set_header X-Forwarded-Host $host;
EOF

    if [ -n "${REALITY_SPIDER_X:-}" ]; then
        cat >"$dir/snippets/deny.conf" <<EOF
location = $REALITY_SPIDER_X {
    return 401;
}

location / {
    return 403;
}
EOF
        cat >"$dir/snippets/selfsteal.conf" <<EOF
root /var/www/site;
index index.html;

location = $REALITY_SPIDER_X {
    return 401;
}

location ~* \.(css|js|svg|webmanifest)$ {
    expires 7d;
    add_header Cache-Control "public, max-age=604800";
    try_files \$uri =404;
}

location / {
    try_files \$uri \$uri/ =404;
}
EOF
    else
        cat >"$dir/snippets/deny.conf" <<'EOF'
location / {
    return 403;
}
EOF
        cat >"$dir/snippets/selfsteal.conf" <<'EOF'
root /var/www/site;
index index.html;

location ~* \.(css|js|svg|webmanifest)$ {
    expires 7d;
    add_header Cache-Control "public, max-age=604800";
    try_files $uri =404;
}

location / {
    try_files $uri $uri/ =404;
}
EOF
    fi

    cat >"$dir/snippets/subscription.conf" <<'EOF'
location = / {
    return 403;
}

location / {
    include /etc/angie/snippets/proxy.conf;
    proxy_intercept_errors on;
    proxy_pass http://127.0.0.1:3010;
}
EOF
}

write_angie_panel_auth() {
    local dir="$1"
    local auth_type="$2"
    local cookie_attrs="Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=2592000"
    local auth_file="$dir/conf.d/panel-auth.conf"

    # Only the master process reads the config, so the secrets can stay root-only
    touch "$auth_file"
    chmod 600 "$auth_file"

    if [ "$auth_type" = "full" ]; then
        printf '%s:%s\n' "$BASIC_AUTH_USER" \
            "$(printf '%s\n' "$BASIC_AUTH_PASSWORD" | openssl passwd -apr1 -stdin)" \
            >"$dir/snippets/.htpasswd"
        # Workers read this file on each request; it holds only a password hash
        chmod 644 "$dir/snippets/.htpasswd"

        cat >"$auth_file" <<EOF
map \$cookie_$PANEL_COOKIE_NAME \$panel_auth_realm {
    "$PANEL_SECRET_KEY" off;
    default "Restricted";
}

map \$host \$panel_set_cookie {
    default "$PANEL_COOKIE_NAME=$PANEL_SECRET_KEY; $cookie_attrs";
}

map \$http_authorization \$panel_upstream_authorization {
    "~*^basic " "";
    default \$http_authorization;
}
EOF

        cat >"$dir/snippets/panel.conf" <<'EOF'
location / {
    auth_basic $panel_auth_realm;
    auth_basic_user_file /etc/angie/snippets/.htpasswd;
    add_header Set-Cookie $panel_set_cookie;

    include /etc/angie/snippets/proxy.conf;
    proxy_set_header Authorization $panel_upstream_authorization;
    proxy_pass http://127.0.0.1:3000;
}
EOF
    else
        cat >"$auth_file" <<EOF
map \$cookie_$PANEL_COOKIE_NAME \$panel_cookie_allowed {
    "$PANEL_SECRET_KEY" 1;
    default 0;
}

map \$arg_$PANEL_COOKIE_NAME \$panel_allowed {
    "$PANEL_SECRET_KEY" 1;
    default \$panel_cookie_allowed;
}

map \$arg_$PANEL_COOKIE_NAME \$panel_set_cookie {
    "$PANEL_SECRET_KEY" "$PANEL_COOKIE_NAME=$PANEL_SECRET_KEY; $cookie_attrs";
    default "";
}
EOF

        cat >"$dir/snippets/panel.conf" <<'EOF'
location / {
    if ($panel_allowed = 0) {
        return 403;
    }
    add_header Set-Cookie $panel_set_cookie;

    include /etc/angie/snippets/proxy.conf;
    proxy_pass http://127.0.0.1:3000;
}
EOF
    fi

    # OAuth providers redirect back without the cookie: SameSite=Strict withholds it on
    # cross-site navigation. Every real callback carries both "code" and "state".
    cat >>"$dir/snippets/panel.conf" <<'EOF'

location ^~ /oauth2/ {
    if ($arg_code = "") {
        return 403;
    }
    if ($arg_state = "") {
        return 403;
    }

    include /etc/angie/snippets/proxy.conf;
    proxy_pass http://127.0.0.1:3000;
}
EOF
}

angie_has_ipv6() {
    grep -q . /proc/net/if_inet6 2>/dev/null
}

angie_http_listens() {
    local params="$1"

    echo "    listen 80$params;"
    if angie_has_ipv6; then
        echo "    listen [::]:80$params;"
    fi
}

angie_tls_listens() {
    local mode="$1"
    local params="$2"

    if [ "$mode" = "xray" ]; then
        echo "    listen 127.0.0.1:$SELFSTEAL_PORT ssl$params;"
    else
        echo "    listen 443 ssl$params;"
        if angie_has_ipv6; then
            echo "    listen [::]:443 ssl$params;"
        fi
    fi
}

write_angie_sites() {
    local dir="$1"
    local mode="$2"
    shift 2

    local site client domain snippet domains=""

    {
        # A failed challenge is retried after 15 minutes: 4 attempts per hour stay
        # under the Let's Encrypt limit of 5 failed validations per hour
        for site in "$@"; do
            IFS=: read -r client domain snippet <<<"$site"
            domains+=" $domain"
            echo "acme_client $client $ACME_DIRECTORY_URL retry_after_error=15m;"
        done

        cat <<EOF

server {
$(angie_http_listens " default_server")
    server_name _;
    include /etc/angie/snippets/errors.conf;
    include /etc/angie/snippets/deny.conf;
}

server {
$(angie_http_listens "")
    server_name$domains;
    include /etc/angie/snippets/errors.conf;
    include /etc/angie/snippets/redirect.conf;
}
EOF

        # Reject TLS handshakes without SNI or with an unknown SNI in both direct and xray modes.
        # Clients must present a configured server_name; direct IP / empty-SNI probes get no cert.
        cat <<EOF

server {
$(angie_tls_listens "$mode" " default_server")
    server_name _;
    ssl_reject_handshake on;
}
EOF

        for site in "$@"; do
            IFS=: read -r client domain snippet <<<"$site"
            cat <<EOF

server {
$(angie_tls_listens "$mode" "")
    http2 on;
    server_name $domain;

    acme $client;
    ssl_certificate \$acme_cert_$client;
    ssl_certificate_key \$acme_cert_key_$client;

    include /etc/angie/snippets/errors.conf;
    include /etc/angie/snippets/$snippet.conf;
}
EOF
        done
    } >"$dir/conf.d/sites.conf"
}

write_angie_tls_fallback_sites() {
    local dir="$1"
    local client="$2"
    local domain="$3"

    cat >"$dir/conf.d/sites.conf" <<EOF
acme_client $client $ACME_DIRECTORY_URL retry_after_error=15m;

server {
$(angie_http_listens " default_server")
    server_name _;
    include /etc/angie/snippets/errors.conf;
    include /etc/angie/snippets/deny.conf;
}

server {
$(angie_http_listens "")
    server_name $domain;

    acme $client;

    include /etc/angie/snippets/errors.conf;
    include /etc/angie/snippets/redirect.conf;
}

server {
    listen 127.0.0.1:$SELFSTEAL_PORT default_server;
    http2 on;
    server_name _;
    include /etc/angie/snippets/errors.conf;
    include /etc/angie/snippets/deny.conf;
}

server {
    listen 127.0.0.1:$SELFSTEAL_PORT;
    http2 on;
    server_name $domain;
    include /etc/angie/snippets/errors.conf;
    include /etc/angie/snippets/selfsteal.conf;
}
EOF
}

write_angie_docker_compose() {
    local dir="$1"
    local mode="$2"
    local container="$3"

    local healthcheck="" site_volume=""
    if [ "$mode" = "xray" ]; then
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
    angie:
        image: $ANGIE_IMAGE
        container_name: $container
        hostname: $container
        restart: unless-stopped
        volumes:
            - ./angie.conf:/etc/angie/angie.conf:ro
            - ./conf.d:/etc/angie/conf.d:ro
            - ./snippets:/etc/angie/snippets:ro
${site_volume}            - $ANGIE_ACME_VOLUME:$ANGIE_ACME_DIR
        network_mode: host
${healthcheck}        logging:
            driver: 'json-file'
            options:
                max-size: '100m'
                max-file: '5'

volumes:
    $ANGIE_ACME_VOLUME:
        driver: local
        external: false
        name: $ANGIE_ACME_VOLUME
EOF

    create_makefile "$dir"
}

setup_angie_panel_only() {
    local auth_type="$1"
    local dir="$REMNAWAVE_DIR/angie"

    write_angie_base_config "$dir"
    write_angie_panel_auth "$dir" "$auth_type"
    write_angie_sites "$dir" "direct" \
        "panel:$PANEL_DOMAIN:panel" \
        "subscription:$SUB_DOMAIN:subscription"
    write_angie_docker_compose "$dir" "direct" "angie-remnawave"
}

setup_angie_all_in_one() {
    local auth_type="$1"
    local dir="$REMNAWAVE_DIR/angie"

    install_fallback_site "$FALLBACK_SITE_DIR" || true
    write_angie_base_config "$dir"
    write_angie_panel_auth "$dir" "$auth_type"
    write_angie_sites "$dir" "xray" \
        "panel:$PANEL_DOMAIN:panel" \
        "subscription:$SUB_DOMAIN:subscription" \
        "selfsteal:$SELF_STEAL_DOMAIN:selfsteal"
    write_angie_docker_compose "$dir" "xray" "angie-remnawave"
}

wait_for_angie_certificates() {
    local dir="$1"
    shift

    local pending=("$@") still_pending client
    local max_wait=180 poll=3 elapsed=0

    show_info "$(t waiting_for_certificates)" "$ORANGE"

    while true; do
        still_pending=()
        for client in "${pending[@]}"; do
            if ! docker compose -f "$dir/docker-compose.yml" exec -T angie \
                test -s "$ANGIE_ACME_DIR/$client/certificate.pem" >/dev/null 2>&1; then
                still_pending+=("$client")
            fi
        done
        pending=("${still_pending[@]}")

        if [ ${#pending[@]} -eq 0 ]; then
            show_success "$(t certificates_ready)"
            return 0
        fi
        if [ $elapsed -ge $max_wait ]; then
            show_warning "$(t certificates_timeout) ${pending[*]}"
            show_warning "$(t certificates_timeout_hint) cd $dir && docker compose logs angie"
            docker compose -f "$dir/docker-compose.yml" logs --no-log-prefix --tail=200 angie 2>&1 |
                grep -E 'acme_client|ACME' | tail -n 10
            return 1
        fi

        sleep $poll
        ((elapsed += poll))
    done
}

# Including module: caddy.sh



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

caddy_hash_password() {
    docker run --rm "$CADDY_IMAGE" caddy hash-password --plaintext "$1" 2>/dev/null | tail -n 1
}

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

setup_caddy_panel_only() {
    local auth_type="$1"
    local dir="$REMNAWAVE_DIR/caddy"

    write_caddy_sites "$dir" "direct" "$auth_type" "" \
        "$PANEL_DOMAIN:panel" \
        "$SUB_DOMAIN:subscription" || return 1
    write_caddy_docker_compose "$dir" "direct" "caddy-remnawave"
}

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

# Including module: nginx.sh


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
    gzip_static on;
    gzip_comp_level 2;
    gzip_min_length 1024;
    gzip_types text/plain text/css application/javascript application/json application/manifest+json image/svg+xml;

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

    location ~* \.(css|js|svg|webmanifest)$ {
        expires 7d;
        add_header Cache-Control "public, max-age=604800";
        try_files \$uri =404;
    }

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

    install_fallback_site "$NGINX_SITE_DIR" || true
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

# Including module: traefik.sh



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

# Including module: web-server.sh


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

node_tls_cert_files() {
    local domain="$1"

    if [ "$WEB_SERVER" = "caddy" ]; then
        local cert_dir="$CADDY_NODE_DATA_DIR${CADDY_CERT_DIR#/data}/$domain"
        echo "$cert_dir/$domain.crt $cert_dir/$domain.key"
    else
        echo "$ANGIE_ACME_DIR/selfsteal/certificate.pem $ANGIE_ACME_DIR/selfsteal/private.key"
    fi
}

# Including module: run-cli.sh

run_remnawave_cli() {
    echo

    # Check if remnawave container is running
    if ! docker ps --format '{{.Names}}' | grep -q '^remnawave$'; then
        show_error "$(t cli_container_not_running)"
        echo -e "${YELLOW}$(t cli_ensure_panel_running)${NC}"
        echo
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 0
    fi

    # Save current file descriptors
    exec 3>&1 4>&2
    exec >/dev/tty 2>&1

    # Run the CLI
    if docker exec -it -e TERM=xterm-256color remnawave remnawave; then
        echo
        show_success "$(t cli_session_completed)"
    else
        echo
        show_error "$(t cli_session_failed)"
        exec 1>&3 2>&4
        echo
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 0
    fi

    # Restore file descriptors
    exec 1>&3 2>&4

    echo
    echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
    read -r
}

# Including module: enable-bbr.sh

is_bbr_enabled() {
  local cc qd
  # Check if BBR is enabled in /etc/sysctl.conf
  if grep -q "net.ipv4.tcp_congestion_control=bbr" /etc/sysctl.conf 2>/dev/null &&
    grep -q "net.core.default_qdisc=fq" /etc/sysctl.conf 2>/dev/null; then
    # Really active?
    cc=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null)
    qd=$(sysctl -n net.core.default_qdisc 2>/dev/null)
    [[ $cc == "bbr" && $qd == "fq" ]] && return 0
  fi
  return 1
}

get_bbr_menu_text() {
  if is_bbr_enabled; then
    echo "$(t bbr_disable)"
  else
    echo "$(t bbr_enable)"
  fi
}

apply_qdisc_now() {
  local dev
  # Check if tc command exists
  if ! command -v tc >/dev/null 2>&1; then
    return 0
  fi
  
  dev=$(ip route 2>/dev/null | awk '/default/ {print $5; exit}')
  [[ -n $dev ]] && tc qdisc replace dev "$dev" root fq 2>/dev/null || true
}

load_bbr_module() {
  # Check if modprobe exists
  if ! command -v modprobe >/dev/null 2>&1; then
    return 0
  fi
  
  # Check if module is already loaded
  if lsmod 2>/dev/null | grep -q tcp_bbr; then
    return 0
  fi
  
  modprobe tcp_bbr 2>/dev/null || true
}

enable_bbr() {
  echo -e "\n${BOLD_GREEN}$(t bbr_enable)${NC}\n"

  load_bbr_module

  # Remove existing BBR settings
  sed -i -E \
    -e '/^\s*net\.core\.default_qdisc\s*=/d' \
    -e '/^\s*net\.ipv4\.tcp_congestion_control\s*=/d' \
    /etc/sysctl.conf 2>/dev/null || true

  # Add BBR settings
  {
    echo "net.core.default_qdisc=fq"
    echo "net.ipv4.tcp_congestion_control=bbr"
  } >>/etc/sysctl.conf

  # Apply settings
  sysctl -p >/dev/null 2>&1

  apply_qdisc_now

  show_success "$(t success_bbr_enabled)"
  echo -e "\n${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
  read -r
}

disable_bbr() {
  echo -e "\n${BOLD_GREEN}$(t bbr_disable)${NC}\n"

  if grep -q "net.ipv4.tcp_congestion_control=bbr" /etc/sysctl.conf 2>/dev/null ||
    grep -q "net.core.default_qdisc=fq" /etc/sysctl.conf 2>/dev/null; then
    show_info "$(t info_removing_bbr_config)"

    sed -i '/net.core.default_qdisc=fq/d' /etc/sysctl.conf 2>/dev/null || true
    sed -i '/net.ipv4.tcp_congestion_control=bbr/d' /etc/sysctl.conf 2>/dev/null || true

    sysctl -w net.ipv4.tcp_congestion_control=cubic >/dev/null 2>&1
    sysctl -w net.core.default_qdisc=fq_codel >/dev/null 2>&1

    show_success "$(t success_bbr_disabled)"
  else
    show_warning "$(t warning_bbr_not_configured)"
  fi

  echo -e "\n${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
  read -r
}

toggle_bbr() {
  if is_bbr_enabled; then
    disable_bbr
  else
    enable_bbr
  fi
}

# Including module: xhttp-sysctl.sh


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

# Including module: show-credentials.sh

show_panel_credentials() {
    echo

    local credentials_file="/opt/remnawave/credentials.txt"

    # Check if credentials file exists
    if [ -f "$credentials_file" ]; then
        echo -e "${BOLD_GREEN}$(t credentials_found)${NC}"
        echo

        # Display file content with proper formatting
        while IFS= read -r line; do
            if [[ "$line" =~ ^[[:space:]]*$ ]]; then
                echo
            elif [[ "$line" =~ ^[[:space:]]*#.*$ ]] || [[ "$line" =~ ^[[:space:]]*\[.*\][[:space:]]*$ ]]; then
                # Headers and comments in yellow
                echo -e "${YELLOW}$line${NC}"
            elif [[ "$line" =~ .*:.*$ ]]; then
                # Key-value pairs: key in orange, value in green
                local key=$(echo "$line" | cut -d':' -f1)
                local value=$(echo "$line" | cut -d':' -f2-)
                echo -e "${ORANGE}$key:${GREEN}$value${NC}"
            else
                # Regular text in default color
                echo -e "${NC}$line"
            fi
        done < "$credentials_file"
    else
        echo -e "${BOLD_RED}$(t credentials_not_found)${NC}"
        echo
        echo -e "${YELLOW}$(t credentials_file_location) ${ORANGE}$credentials_file${NC}"
        echo
        echo -e "${YELLOW}$(t credentials_reasons)${NC}"
        echo -e "  • $(t credentials_reason_not_installed)"
        echo -e "  • $(t credentials_reason_incomplete)"
        echo -e "  • $(t credentials_reason_deleted)"
        echo
        echo -e "${YELLOW}$(t credentials_try_install)${NC}"
    fi

    echo
    echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
    read -r
}

# Including module: panel-access.sh


get_panel_access_conf() {
    if [ "$(detect_panel_web_server)" = "caddy" ]; then
        echo "$REMNAWAVE_DIR/caddy/conf.d/emergency.caddy"
    else
        echo "$REMNAWAVE_DIR/angie/conf.d/zz-emergency.conf"
    fi
}

check_panel_for_access() {
    if [ ! -f "$REMNAWAVE_DIR/$(detect_panel_web_server)/docker-compose.yml" ]; then
        show_error "$(t panel_access_dir_not_found)"
        return 1
    fi
    return 0
}

is_ufw_active() {
    if ! command -v ufw >/dev/null 2>&1; then
        return 1
    fi
    if ! ufw status | grep -q "Status: active"; then
        return 1
    fi
    return 0
}

open_firewall_port() {
    if is_ufw_active; then
        ufw allow 8443/tcp >/dev/null 2>&1
        ufw reload >/dev/null 2>&1
    fi
}

close_firewall_port() {
    if is_ufw_active; then
        if ufw status | grep -q "8443.*ALLOW"; then
            ufw delete allow 8443/tcp >/dev/null 2>&1
            ufw reload >/dev/null 2>&1
            return 0
        fi
    fi
    return 1
}

is_firewall_port_open() {
    if is_ufw_active; then
        ufw status | grep -q "8443.*ALLOW"
        return $?
    fi
    # If UFW is not active, consider port as open (no firewall blocking)
    return 0
}

get_auth_type() {
    if [ -f "$REMNAWAVE_DIR/angie/snippets/.htpasswd" ] ||
        grep -q "basic_auth" "$REMNAWAVE_DIR/caddy/Caddyfile" 2>/dev/null; then
        echo "full"
    else
        echo "cookie"
    fi
}

get_panel_domain() {
    grep "PANEL URL:" "$REMNAWAVE_DIR/credentials.txt" | sed 's|PANEL URL: https://||' | cut -d'/' -f1 | cut -d'?' -f1
}

get_panel_access_link() {
    local credentials_file="$REMNAWAVE_DIR/credentials.txt"

    if [ ! -f "$credentials_file" ]; then
        echo ""
        return 1
    fi

    local panel_domain=$(get_panel_domain)

    if [ "$(get_auth_type)" = "cookie" ]; then
        # For cookie-auth reuse the secret query from credentials URL
        local secret_query=$(grep "PANEL URL:" "$credentials_file" | sed 's/.*?//')
        echo "https://${panel_domain}:8443/auth/login?${secret_query}"
    else
        # For full-auth the Basic Auth credentials are requested by the browser
        echo "https://${panel_domain}:8443/auth/login"
    fi
}

has_8443_section() {
    [ -f "$(get_panel_access_conf)" ]
}

add_8443_section() {
    local panel_domain=$(get_panel_domain)

    # Caddy picks up the issued certificate for the same domain on any port
    if [ "$(detect_panel_web_server)" = "caddy" ]; then
        cat >"$(get_panel_access_conf)" <<EOF
https://$panel_domain:8443 {
    import panel
}
EOF
        return
    fi

    cat >"$(get_panel_access_conf)" <<EOF
server {
    listen 8443 ssl default_server;
    server_name _;
    ssl_reject_handshake on;
}

server {
    listen 8443 ssl;
    http2 on;
    server_name $panel_domain;

    ssl_certificate \$acme_cert_panel;
    ssl_certificate_key \$acme_cert_key_panel;

    include /etc/angie/snippets/errors.conf;
    include /etc/angie/snippets/panel.conf;
}
EOF
}

remove_8443_section() {
    rm -f "$(get_panel_access_conf)"
}

restart_web_server() {
    local web_server=$(detect_panel_web_server)
    docker compose -f "$REMNAWAVE_DIR/$web_server/docker-compose.yml" restart "$web_server" >/dev/null 2>&1
}

open_panel_access() {
    if ! check_panel_for_access; then
        return 1
    fi

    # Check if already fully open (section exists and firewall allows)
    if has_8443_section && is_firewall_port_open; then
        show_warning "$(t panel_access_already_open)"
        local access_link=$(get_panel_access_link)
        if [ -n "$access_link" ]; then
            echo
            echo -e "${BOLD_GREEN}$(t panel_access_link)${NC}"
            echo -e "${access_link}"
            echo
        fi
        return 0
    fi

    # Run enabling with spinner
    (
        # Add 8443 server block if not exists
        if ! has_8443_section; then
            add_8443_section
            restart_web_server
            sleep 2
        fi

        # Open port in firewall
        open_firewall_port
    ) &
    spinner $! "$(t panel_access_enabling)"

    local access_link=$(get_panel_access_link)

    echo
    show_success "$(t panel_access_port_opened)"
    echo
    if [ -n "$access_link" ]; then
        echo -e "${BOLD_GREEN}$(t panel_access_link)${NC}"
        echo -e "${access_link}"
        echo
    fi
    show_warning "$(t panel_access_warning)"
    echo
}

close_panel_access() {
    if ! check_panel_for_access; then
        return 1
    fi

    # Check if already closed
    if ! has_8443_section && ! is_firewall_port_open; then
        show_info "$(t panel_access_already_closed)"
        return 0
    fi

    # Run disabling with spinner
    (
        # Remove 8443 server block if exists
        if has_8443_section; then
            remove_8443_section
            restart_web_server
        fi

        # Close port in firewall
        close_firewall_port
    ) &
    spinner $! "$(t panel_access_disabling)"

    echo
    show_success "$(t panel_access_port_closed)"
}

show_panel_access_menu() {
    clear
    echo -e "${BOLD_GREEN}$(t panel_access_menu_title)${NC}"
    echo
    echo -e "${GREEN}1.${NC} $(t panel_access_open)"
    echo -e "${GREEN}2.${NC} $(t panel_access_close)"
    echo
    echo -e "${GREEN}0.${NC} $(t panel_access_back)"
    echo
    echo -ne "${BOLD_BLUE_MENU}$(t main_menu_select_option) ${NC}"
}

manage_panel_access() {
    # Check if panel is installed first
    if ! check_panel_for_access; then
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return
    fi

    while true; do
        show_panel_access_menu
        read choice

        case $choice in
        1)
            open_panel_access
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            ;;
        2)
            close_panel_access
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            ;;
        0)
            return
            ;;
        *)
            show_error "$(t error_invalid_choice)"
            sleep 1
            ;;
        esac
    done
}

# Including module: update.sh


check_images_updated() {
    local compose_dir="$1"

    cd "$compose_dir" || {
        echo "error"
        return
    }

    # Get list of images from compose file
    local images_list containers
    if ! images_list=$(docker compose config --images 2>/dev/null) || [ -z "$images_list" ]; then
        echo "error"
        return
    fi
    if ! containers=$(docker compose ps -aq 2>/dev/null); then
        echo "error"
        return
    fi

    local updates_found=false

    # Check each image individually
    local image before after container running_image running_id
    while IFS= read -r image; do
        if [ -n "$image" ]; then
            before=$(docker image inspect -f '{{.Id}}' "$image" 2>/dev/null) || before=""
            if ! docker pull "$image" >/dev/null 2>&1; then
                echo "error"
                return
            fi
            if ! after=$(docker image inspect -f '{{.Id}}' "$image" 2>/dev/null); then
                echo "error"
                return
            fi
            if [ "$before" != "$after" ]; then
                updates_found=true
            fi
            # An earlier pull may have left containers using the old image.
            # Check every service, including the database and cache.
            while IFS= read -r container; do
                [ -n "$container" ] || continue
                running_image=$(docker inspect -f '{{.Config.Image}}' "$container" 2>/dev/null) || continue
                running_id=$(docker inspect -f '{{.Image}}' "$container" 2>/dev/null) || continue
                if [ "$running_image" = "$image" ] && [ "$running_id" != "$after" ]; then
                    updates_found=true
                fi
            done <<< "$containers"
        fi
    done <<< "$images_list"

    if [ "$updates_found" = true ]; then
        echo "updated"
    else
        echo "no_updates"
    fi
}

verify_container_running() {
    local container="$1"
    local checks="${2:-5}"
    local i state restarts baseline

    baseline=$(docker inspect -f '{{.RestartCount}}' "$container" 2>/dev/null) || return 1

    for ((i = 0; i < checks; i++)); do
        state=$(docker inspect -f '{{.State.Status}}' "$container" 2>/dev/null)
        if [ "$state" != "running" ]; then
            return 1
        fi
        # A grown RestartCount means a crash between polls
        restarts=$(docker inspect -f '{{.RestartCount}}' "$container" 2>/dev/null)
        if [ "$restarts" != "$baseline" ]; then
            return 1
        fi
        sleep 1
    done

    return 0
}

migrate_panel_to_v3() {
    local panel_dir="$1"
    local compose_file="$panel_dir/docker-compose.yml"
    local env_file="$panel_dir/.env"

    # APP_SECRET identifies a 3.x install using :latest.
    # Offering to stay on 2.x here would downgrade its database.
    if grep -qE 'image:[[:space:]]*remnawave/backend:latest[[:space:]]*$' "$compose_file" &&
        grep -q '^APP_SECRET=' "$env_file" 2>/dev/null; then
        sed -i -E "s#^([[:space:]]*image:[[:space:]]*)remnawave/backend:latest[[:space:]]*\$#\1remnawave/backend:${PINNED_BACKEND_TAG}#" "$compose_file"
        return 0
    fi

    # Keep 2.x when the user selects it explicitly.
    if [[ "$REMNAWAVE_BRANCH" =~ ^2\. ]]; then
        sed -i -E 's#^([[:space:]]*image:[[:space:]]*)remnawave/backend:latest[[:space:]]*$#\1remnawave/backend:2#' "$compose_file"
        return 0
    fi

    if ! grep -qE '^[[:space:]]*image:[[:space:]]*remnawave/backend:(2([.][0-9]+)*|latest)[[:space:]]*$' "$compose_file"; then
        return 0
    fi

    echo
    echo -e "${YELLOW}$(t update_major_v3_title)${NC}"
    echo -e "${YELLOW}$(t update_major_v3_details)${NC}"
    echo -e "${BLUE}$(t update_warning_panel_releases)${NC}"
    echo

    if ! prompt_yes_no "$(t update_major_v3_confirm)" "$YELLOW"; then
        # :latest would still pull 3.x — pin declined installs to the 2.x major
        sed -i -E 's#^([[:space:]]*image:[[:space:]]*)remnawave/backend:latest[[:space:]]*$#\1remnawave/backend:2#' "$compose_file"
        show_info "$(t update_major_v3_skipped)"
        return 0
    fi

    local stamp=$(date +%Y%m%d-%H%M%S)
    local env_backup=""
    cp "$compose_file" "$compose_file.bak-$stamp"

    if [ -f "$env_file" ]; then
        cp "$env_file" "$env_file.bak-$stamp"
        env_backup="$env_file.bak-$stamp"

        # Keep the JWT_AUTH_SECRET value — it signs the admin session and the
        # subscription page API token
        if ! grep -q '^APP_SECRET=' "$env_file"; then
            if grep -q '^JWT_AUTH_SECRET=' "$env_file"; then
                sed -i 's/^JWT_AUTH_SECRET=/APP_SECRET=/' "$env_file"
            else
                echo "APP_SECRET=$(openssl rand -hex 32 | tr -d '\n')" >>"$env_file"
                show_warning "$(t update_major_v3_new_secret)"
            fi
        fi

        # Gone in 3.0.0, dropped only to keep .env tidy
        sed -i '/^JWT_API_TOKENS_SECRET=/d' "$env_file"
    fi

    sed -i -E 's#^([[:space:]]*image:[[:space:]]*)remnawave/backend:(2([.][0-9]+)*|latest)[[:space:]]*$#\1remnawave/backend:3#' "$compose_file"

    show_success "$(t update_major_v3_done) ${env_backup:-$compose_file.bak-$stamp}"
    return 0
}

container_image_outdated() {
    local compose_file="$1"
    local image_prefix="$2"
    local container="$3"

    [ -f "$compose_file" ] || return 1

    local compose_image running_image
    compose_image=$(sed -nE "s#^[[:space:]]*image:[[:space:]]*(${image_prefix}:[^[:space:]]+)[[:space:]]*\$#\1#p" "$compose_file" | head -n1) || compose_image=""
    running_image=$(docker inspect -f '{{.Config.Image}}' "$container" 2>/dev/null) || running_image=""

    [ -n "$compose_image" ] && [ -n "$running_image" ] && [ "$running_image" != "$compose_image" ]
}

sync_pinned_image() {
    local compose_file="$1"
    local image_prefix="$2"
    local target_tag="$3"
    local latest_alias_major="$4"
    local previous_major="${5:-}"

    [ -f "$compose_file" ] || return 0

    # Keep dev/alpha on their rolling tags.
    case "$REMNAWAVE_BRANCH" in
    dev | alpha) return 0 ;;
    esac

    local current
    current=$(sed -nE "s#^[[:space:]]*image:[[:space:]]*${image_prefix}:([^[:space:]]+)[[:space:]]*\$#\1#p" "$compose_file" | head -n1) || return 0
    [ -n "$current" ] || return 0
    [ "$current" != "$target_tag" ] || return 0

    local target_major="${target_tag%%.*}"
    local allowed="^(${target_major}|${target_major}\.[0-9.]+)\$"
    if [ -n "$previous_major" ]; then
        allowed="^(${target_major}|${target_major}\.[0-9.]+|${previous_major}|${previous_major}\.[0-9.]+)\$"
    fi
    if [ "$current" != latest ] || [ -z "$latest_alias_major" ]; then
        [[ "$current" =~ $allowed ]] || return 0
        # Keep newer versions installed manually.
        if [ "$(printf '%s\n' "$current" "$target_tag" | sort -V | tail -n1)" = "$current" ]; then
            return 0
        fi
    fi

    sed -i -E "s#^([[:space:]]*image:[[:space:]]*)${image_prefix}:[^[:space:]]+[[:space:]]*\$#\1${image_prefix}:${target_tag}#" "$compose_file"
}

sync_panel_companion_images() {
    local panel_file="$1" sub_file="$2" node_file="$3"
    local node_tag sub_tag previous_node="" previous_sub=""

    if grep -qE 'image:[[:space:]]*remnawave/backend:2([.][0-9]+)*[[:space:]]*$' "$panel_file"; then
        node_tag="$LEGACY_NODE_TAG"
        sub_tag="$LEGACY_SUBPAGE_TAG"
    elif grep -qE 'image:[[:space:]]*remnawave/backend:3([.][0-9]+)*[[:space:]]*$' "$panel_file"; then
        node_tag="$PINNED_NODE_TAG"
        sub_tag="$PINNED_SUBPAGE_TAG"
        previous_node=2
        previous_sub=7
    else
        return 0
    fi

    sync_pinned_image "$sub_file" "remnawave/subscription-page" "$sub_tag" "8" "$previous_sub"
    sync_pinned_image "$node_file" "remnawave/node" "$node_tag" "3" "$previous_node"
}

sync_standalone_node_image() {
    local compose_file="$1"
    local target_tag="$REMNAWAVE_NODE_TAG" previous_major=""

    if [[ "$target_tag" == 3.* ]] &&
        grep -qE 'image:[[:space:]]*remnawave/node:(2([.][0-9]+)*|latest)[[:space:]]*$' "$compose_file"; then
        if prompt_yes_no "$(t update_node_v3_confirm)" "$YELLOW"; then
            previous_major=2
        else
            target_tag="$LEGACY_NODE_TAG"
        fi
    fi

    sync_pinned_image "$compose_file" "remnawave/node" "$target_tag" "3" "$previous_major"
}

fix_reality_min_client_ver() {
    local panel_url="127.0.0.1:3000"
    local panel_dir="${REMNAWAVE_DIR:-/opt/remnawave}"
    local PANEL_USERNAME PANEL_PASSWORD PANEL_DOMAIN PANEL_TOKEN

    [ -d "$panel_dir" ] || return 0
    docker ps --format '{{.Names}}' | grep -q '^remnawave$' || return 0
    [ -f "$panel_dir/credentials.txt" ] || return 0

    # Skip profile repair if panel login fails.
    extract_panel_credentials_docker >/dev/null 2>&1 || return 0
    authenticate_panel_docker >/dev/null 2>&1 || return 0

    local temp_file=$(mktemp)
    make_api_request "GET" "http://$panel_url/api/config-profiles" "$PANEL_TOKEN" "$PANEL_DOMAIN" "" >"$temp_file" 2>&1 &
    spinner $! "$(t update_reality_fix_checking)"
    local profiles_response=$(cat "$temp_file")
    rm -f "$temp_file"

    [ -n "$profiles_response" ] || return 0

    local affected
    affected=$(echo "$profiles_response" | jq -c '
        [ .response.configProfiles[]?
          | select(.config | type == "object")
          | select([ .config.inbounds[]?
                     | select(type == "object")
                     | select(.streamSettings.security == "reality")
                     | select((.streamSettings.realitySettings.minClientVer // "") == "") ] | length > 0)
          | {uuid, name} ]' 2>/dev/null) || return 0

    local total
    total=$(echo "$affected" | jq 'length' 2>/dev/null) || return 0
    [ -n "$total" ] && [ "$total" -gt 0 ] 2>/dev/null || return 0

    echo
    echo -e "${YELLOW}$(t update_reality_fix_title)${NC}"
    echo -e "${YELLOW}$(t update_reality_fix_details)${NC}"
    echo -e "${BLUE}$(t update_reality_fix_profiles): $(echo "$affected" | jq -r 'map(.name) | join(", ")')${NC}"
    echo

    if ! prompt_yes_no "$(t update_reality_fix_confirm)" "$YELLOW"; then
        show_info "$(t update_reality_fix_skipped)"
        return 0
    fi

    local fixed=0
    local profile profile_uuid profile_name current_config updated_config update_data update_response update_temp

    # Process substitution keeps the counter in this shell
    while IFS= read -r profile; do
        [ -n "$profile" ] || continue
        profile_uuid=$(echo "$profile" | jq -r '.uuid')
        profile_name=$(echo "$profile" | jq -r '.name // .uuid')

        # Re-read the profile to keep edits made during the confirmation prompt.
        current_config=$(make_api_request "GET" "http://$panel_url/api/config-profiles/$profile_uuid" "$PANEL_TOKEN" "$PANEL_DOMAIN" "" |
            jq -ce '.response.config | select(type == "object")') || {
            show_warning "$(t update_reality_fix_failed): $profile_name"
            continue
        }
        [ -n "$current_config" ] && [ "$current_config" != "null" ] || continue

        # An empty string uses Xray's default minimum. Keep explicit versions.
        updated_config=$(echo "$current_config" | jq -c '
            (.inbounds[]?
             | select(type == "object")
             | select(.streamSettings.security == "reality")
             | select((.streamSettings.realitySettings.minClientVer // "") == "")
             | .streamSettings.realitySettings.minClientVer) = "0.0.0"') || {
            show_warning "$(t update_reality_fix_failed): $profile_name"
            continue
        }

        update_data=$(jq -n --arg uuid "$profile_uuid" --argjson config "$updated_config" '{uuid: $uuid, config: $config}')

        update_temp=$(mktemp)
        make_api_request "PATCH" "http://$panel_url/api/config-profiles" "$PANEL_TOKEN" "$PANEL_DOMAIN" "$update_data" >"$update_temp" 2>&1 &
        spinner $! "$(t update_reality_fix_updating) ($profile_name)"
        update_response=$(cat "$update_temp")
        rm -f "$update_temp"

        if echo "$update_response" | jq -e '.response.uuid' >/dev/null 2>&1; then
            fixed=$((fixed + 1))
        else
            show_warning "$(t update_reality_fix_failed): $profile_name"
        fi
    done < <(echo "$affected" | jq -c '.[]')

    if [ "$fixed" -gt 0 ]; then
        show_success "$(t update_reality_fix_done): $fixed"
    fi

    return 0
}

show_update_warning() {
    local component_type="$1"  # "panel", "node", or "all"

    echo
    echo -e "${YELLOW}$(t update_warning_title)${NC}"
    echo
    echo -e "${YELLOW}$(t update_warning_backup)${NC}"
    echo -e "${YELLOW}$(t update_warning_changelog)${NC}"

    # Show relevant changelog links based on component type
    if [[ "$component_type" == "panel" || "$component_type" == "all" ]]; then
        echo -e "${BLUE}$(t update_warning_panel_releases)${NC}"
    fi
    if [[ "$component_type" == "node" || "$component_type" == "all" ]]; then
        echo -e "${BLUE}$(t update_warning_node_releases)${NC}"
    fi

    echo -e "${YELLOW}$(t update_warning_downtime)${NC}"
    echo

    # Ask for confirmation
    if ! prompt_yes_no "$(t update_warning_confirm)" "$YELLOW"; then
        show_info "$(t update_cancelled)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 1
    fi

    return 0
}

update_panel_only() {
    echo

    # Check if panel directory exists
    if [ ! -d /opt/remnawave ]; then
        show_error "$(t update_panel_dir_not_found)"
        show_error "$(t update_install_first)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 0
    fi

    # Check for docker-compose.yml in panel directory
    if [ ! -f /opt/remnawave/docker-compose.yml ]; then
        show_error "$(t update_compose_not_found)"
        show_error "$(t update_installation_corrupted)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 0
    fi

    # Check if node exists on same server (node-only or all-in-one path)
    local node_dir=$(get_node_dir)
    NODE_EXISTS=false
    if [ -f "$node_dir/docker-compose.yml" ]; then
        NODE_EXISTS=true
    fi

    # Show warning and get confirmation
    if [ "$NODE_EXISTS" = true ]; then
        if ! show_update_warning "all"; then
            return 0
        fi
    else
        if ! show_update_warning "panel"; then
            return 0
        fi
    fi
    
    # Check if subscription page exists (new or legacy path)
    local sub_page_dir=$(get_subscription_page_dir)
    SUBSCRIPTION_PAGE_EXISTS=false
    if [ -f "$sub_page_dir/docker-compose.yml" ]; then
        SUBSCRIPTION_PAGE_EXISTS=true
    fi

    # Offer the 2.x -> 3.x migration before pulling anything
    migrate_panel_to_v3 "/opt/remnawave"

    # Offer profile repair even when there are no image updates.
    fix_reality_min_client_ver

    # Update compose tags to the versions listed in the installer.
    sync_pinned_image "/opt/remnawave/docker-compose.yml" "remnawave/backend" "$REMNAWAVE_BACKEND_TAG" ""
    sync_panel_companion_images "/opt/remnawave/docker-compose.yml" \
        "$sub_page_dir/docker-compose.yml" "$node_dir/docker-compose.yml"

    # Check for updates and track what needs restart
    local panel_updated=false
    local subscription_updated=false
    local node_updated=false
    local any_updates=false

    # Changed tags need a recreate even if the image is already downloaded.
    # This also handles an interrupted migration.
    if container_image_outdated "/opt/remnawave/docker-compose.yml" "remnawave/backend" "remnawave"; then
        panel_updated=true
        any_updates=true
    fi
    if [ "$SUBSCRIPTION_PAGE_EXISTS" = true ] &&
        container_image_outdated "$sub_page_dir/docker-compose.yml" "remnawave/subscription-page" "remnawave-subscription-page"; then
        subscription_updated=true
        any_updates=true
    fi
    if [ "$NODE_EXISTS" = true ] &&
        container_image_outdated "$node_dir/docker-compose.yml" "remnawave/node" "remnanode"; then
        node_updated=true
        any_updates=true
    fi

    # Check panel updates
    show_info "$(t update_checking_images)" "$ORANGE"
    local result_file=$(mktemp)
    check_images_updated "/opt/remnawave" >"$result_file" &
    local check_pid=$!
    spinner $check_pid "$(t update_checking_images)"
    wait $check_pid
    local panel_result=$(<"$result_file")
    rm -f "$result_file"

    if [ "$panel_result" = "updated" ]; then
        panel_updated=true
        any_updates=true
    elif [ "$panel_result" = "error" ]; then
        show_error "$(t update_pull_failed)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 1
    fi

    # Check subscription page updates if exists
    if [ "$SUBSCRIPTION_PAGE_EXISTS" = true ]; then
        result_file=$(mktemp)
        check_images_updated "$sub_page_dir" >"$result_file" &
        local check_pid=$!
        spinner $check_pid "$(t update_checking_images)"
        wait $check_pid
        local subscription_result=$(<"$result_file")
        rm -f "$result_file"

        if [ "$subscription_result" = "updated" ]; then
            subscription_updated=true
            any_updates=true
        elif [ "$subscription_result" = "error" ]; then
            show_error "$(t update_pull_failed)"
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            return 1
        fi
    fi

    # Check node updates if exists on same server
    if [ "$NODE_EXISTS" = true ]; then
        result_file=$(mktemp)
        check_images_updated "$node_dir" >"$result_file" &
        local check_pid=$!
        spinner $check_pid "$(t update_checking_images)"
        wait $check_pid
        local node_result=$(<"$result_file")
        rm -f "$result_file"

        if [ "$node_result" = "updated" ]; then
            node_updated=true
            any_updates=true
        elif [ "$node_result" = "error" ]; then
            show_error "$(t update_pull_failed)"
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            return 1
        fi
    fi

    # If no updates available, exit early
    if [ "$any_updates" = false ]; then
        show_success "$(t update_no_updates_available)"
        show_info "$(t update_no_restart_needed)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 0
    fi

    # Show what will be updated
    show_info "$(t update_images_updated)"

    # Recreate updated services with new images
    show_info "$(t update_starting_services)" "$ORANGE"

    # Recreate panel if it was updated
    if [ "$panel_updated" = true ]; then
        cd /opt/remnawave && docker compose up -d --remove-orphans --force-recreate >/dev/null 2>&1 &
        local recreate_pid=$!
        spinner $recreate_pid "$(t update_starting_services)"
        if ! wait $recreate_pid; then
            show_error "$(t update_recreate_panel_failed)"
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            return 1
        fi

        # A broken .env makes the panel exit right after start; the first 3.x boot
        # also runs DB migrations, hence the long window
        show_info "$(t update_verifying_panel)" "$ORANGE"
        if ! verify_container_running "remnawave" 15; then
            show_error "$(t update_panel_not_running)"
            show_error "$(t update_check_logs)"
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            return 1
        fi
    fi

    # Recreate subscription page if it was updated
    if [ "$SUBSCRIPTION_PAGE_EXISTS" = true ] && [ "$subscription_updated" = true ]; then
        cd "$sub_page_dir" && docker compose up -d --remove-orphans --force-recreate >/dev/null 2>&1 &
        local recreate_pid=$!
        spinner $recreate_pid "$(t update_starting_services)"
        if ! wait $recreate_pid; then
            show_error "$(t update_recreate_subscription_failed)"
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            return 1
        fi
    fi

    # Recreate node if it was updated
    if [ "$NODE_EXISTS" = true ] && [ "$node_updated" = true ]; then
        cd "$node_dir" && docker compose up -d --remove-orphans --force-recreate >/dev/null 2>&1 &
        local recreate_pid=$!
        spinner $recreate_pid "$(t update_starting_services)"
        if ! wait $recreate_pid; then
            show_error "$(t update_recreate_node_failed)"
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            return 1
        fi
    fi
    
    # Clean unused images
    show_info "$(t update_cleaning_images)" "$ORANGE"
    docker image prune -f >/dev/null 2>&1 &
    spinner $! "$(t update_cleaning_images)"
    
    # Show success message
    if [ "$NODE_EXISTS" = true ]; then
        show_success "$(t update_all_success)"
    else
        show_success "$(t update_panel_success)"
    fi
    
    show_info "$(t update_cleanup_complete)"
    
    echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
    read -r
}

update_node_only() {
    echo

    local node_dir=$(get_node_dir)

    # Check if node directory exists
    if [ ! -d "$node_dir" ]; then
        show_error "$(t update_node_dir_not_found)"
        show_error "$(t update_install_first)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 0
    fi

    # Check for docker-compose.yml in node directory
    if [ ! -f "$node_dir/docker-compose.yml" ]; then
        show_error "$(t update_compose_not_found)"
        show_error "$(t update_installation_corrupted)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 0
    fi

    # Show warning and get confirmation
    if ! show_update_warning "node"; then
        return 0
    fi

    # Select the node version before pulling its image.
    sync_standalone_node_image "$node_dir/docker-compose.yml"

    # Check for updates
    show_info "$(t update_checking_images)" "$ORANGE"
    local result_file=$(mktemp)
    check_images_updated "$node_dir" >"$result_file" &
    local check_pid=$!
    spinner $check_pid "$(t update_checking_images)"
    wait $check_pid
    local node_result=$(<"$result_file")
    rm -f "$result_file"

    # A changed tag still needs a recreate when its image is already downloaded.
    if [ "$node_result" != "error" ] && container_image_outdated "$node_dir/docker-compose.yml" "remnawave/node" "remnanode"; then
        node_result="updated"
    fi

    if [ "$node_result" = "updated" ]; then
        show_info "$(t update_images_updated)"
    elif [ "$node_result" = "no_updates" ]; then
        show_success "$(t update_no_updates_available)"
        show_info "$(t update_no_restart_needed)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 0
    else
        show_error "$(t update_pull_failed)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 1
    fi

    # Recreate services with new images
    show_info "$(t update_starting_services)" "$ORANGE"
    cd "$node_dir" && docker compose up -d --remove-orphans --force-recreate >/dev/null 2>&1 &
    local recreate_pid=$!
    spinner $recreate_pid "$(t update_starting_services)"
    if ! wait $recreate_pid; then
        show_error "$(t update_recreate_node_failed)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 1
    fi
    
    # Clean unused images
    show_info "$(t update_cleaning_images)" "$ORANGE"
    docker image prune -f >/dev/null 2>&1 &
    spinner $! "$(t update_cleaning_images)"
    
    show_success "$(t update_node_success)"
    show_info "$(t update_cleanup_complete)"
    
    echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
    read -r
}

show_update_menu() {
    clear
    echo -e "${BOLD_GREEN}$(t update_menu_title)${NC}"
    echo
    echo -e "${YELLOW}$(t update_menu_panel_only)${NC}"
    echo -e "${GREEN}1.${NC} $(t update_menu_panel_update)"
    echo
    echo -e "${YELLOW}$(t update_menu_node_only)${NC}"
    echo -e "${GREEN}2.${NC} $(t update_menu_node_separate)"
    echo
    echo -e "${GREEN}0.${NC} $(t update_menu_back)"
    echo
    echo -ne "${BOLD_BLUE_MENU}$(t main_menu_select_option) ${NC}"
}

handle_update_menu() {
    while true; do
        show_update_menu
        read choice

        case $choice in
        1)
            update_panel_only
            ;;
        2)
            update_node_only
            ;;
        0)
            return
            ;;
        *)
            clear
            echo -e "${BOLD_RED}$(t error_invalid_choice)${NC}"
            sleep 1
            ;;
        esac
    done
}

# Including module: warp-docker-integration.sh


check_installation_type() {
    if [ -d /opt/remnawave ] && docker ps --format '{{.Names}}' | grep -q '^remnawave$'; then
        if [ -d /opt/remnawave/node ] && docker ps --format '{{.Names}}' | grep -q '^remnanode$'; then
            echo "all-in-one"
        else
            echo "panel-only"
        fi
    elif [ -d /opt/remnanode ] && docker ps --format '{{.Names}}' | grep -q '^remnanode$'; then
        echo "node-only"
    else
        echo "none"
    fi
}

check_panel_installation_docker() {
    if [ ! -d /opt/remnawave ]; then
        show_error "$(t warp_panel_not_found)"
        echo -e "${YELLOW}$(t update_install_first)${NC}"
        echo
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 1
    fi

    if ! docker ps --format '{{.Names}}' | grep -q '^remnawave$'; then
        show_error "$(t warp_panel_not_running)"
        echo -e "${YELLOW}$(t cli_ensure_panel_running)${NC}"
        echo
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 1
    fi

    if [ ! -f /opt/remnawave/credentials.txt ]; then
        show_error "$(t warp_credentials_not_found)"
        echo
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 1
    fi

    return 0
}

extract_panel_credentials_docker() {
    local credentials_file="/opt/remnawave/credentials.txt"
    
    PANEL_USERNAME=$(grep "REMNAWAVE ADMIN USERNAME:" "$credentials_file" | cut -d':' -f2 | xargs)
    PANEL_PASSWORD=$(grep "REMNAWAVE ADMIN PASSWORD:" "$credentials_file" | cut -d':' -f2 | xargs)
    PANEL_DOMAIN=$(grep "PANEL URL:" "$credentials_file" | cut -d'/' -f3 | cut -d'?' -f1)
    
    if [ -z "$PANEL_USERNAME" ]; then
        PANEL_USERNAME=$(grep "SUPERADMIN USERNAME:" "$credentials_file" | cut -d':' -f2 | xargs)
        PANEL_PASSWORD=$(grep "SUPERADMIN PASSWORD:" "$credentials_file" | cut -d':' -f2 | xargs)
    fi
    
    if [ -z "$PANEL_USERNAME" ] || [ -z "$PANEL_PASSWORD" ] || [ -z "$PANEL_DOMAIN" ]; then
        show_error "$(t warp_failed_auth)"
        return 1
    fi
    
    return 0
}

authenticate_panel_docker() {
    local panel_url="127.0.0.1:3000"
    local api_url="http://${panel_url}/api/auth/login"
    
    local temp_file=$(mktemp)
    local login_data="{\"username\":\"$PANEL_USERNAME\",\"password\":\"$PANEL_PASSWORD\"}"
    
    make_api_request "POST" "$api_url" "" "$PANEL_DOMAIN" "$login_data" >"$temp_file" 2>&1 &
    spinner $! "$(t warp_authenticating_panel)"
    local response=$(cat "$temp_file")
    rm -f "$temp_file"
    
    if [ -z "$response" ]; then
        show_error "$(t warp_failed_auth)"
        return 1
    fi
    
    if [[ "$response" == *"accessToken"* ]]; then
        PANEL_TOKEN=$(echo "$response" | jq -r '.response.accessToken')
        if [ -z "$PANEL_TOKEN" ] || [ "$PANEL_TOKEN" = "null" ]; then
            show_error "$(t warp_failed_auth)"
            return 1
        fi
        return 0
    else
        show_error "$(t warp_failed_auth)"
        return 1
    fi
}

get_nodes_list() {
    local panel_url="127.0.0.1:3000"
    local nodes_response=$(get_nodes "$panel_url" "$PANEL_TOKEN" "$PANEL_DOMAIN")
    
    if [ $? -ne 0 ] || [ -z "$nodes_response" ]; then
        show_error "$(t warp_no_nodes_found)"
        return 1
    fi
    
    NODES_JSON=$(echo "$nodes_response" | jq -r '.response // empty')
    if [ -z "$NODES_JSON" ] || [ "$NODES_JSON" = "null" ] || [ "$NODES_JSON" = "[]" ]; then
        show_error "$(t warp_no_nodes_found)"
        return 1
    fi
    
    return 0
}

select_nodes_for_warp() {
    local installation_type="$1"
    local nodes_count=$(echo "$NODES_JSON" | jq '. | length')
    
    if [ "$nodes_count" -eq 0 ]; then
        show_error "$(t warp_no_nodes_found)"
        return 1
    fi
    
    SELECTED_NODES=()
    SELECTED_NODE_ADDRESSES=()
    HAS_LOCAL_NODE=false
    
    if [ "$nodes_count" -eq 1 ]; then
        local node_uuid=$(echo "$NODES_JSON" | jq -r ".[0].uuid")
        local node_address=$(echo "$NODES_JSON" | jq -r ".[0].address")
        local node_name=$(echo "$NODES_JSON" | jq -r ".[0].name")
        
        SELECTED_NODES+=("$node_uuid|$node_name")
        SELECTED_NODE_ADDRESSES+=("$node_address")
        
        if [[ "$node_address" == "172.17.0.1" ]] || [[ "$node_address" == "127.0.0.1" ]] || [[ "$node_address" == "localhost" ]]; then
            HAS_LOCAL_NODE=true
            show_info "$(t warp_single_local_node_detected): $node_name - $node_address"
        else
            show_info "$(t warp_single_remote_node_detected): $node_name - $node_address"
        fi
        
        return 0
    fi
    
    local nodes_array=()
    local i=0
    while [ $i -lt "$nodes_count" ]; do
        local node_name=$(echo "$NODES_JSON" | jq -r ".[$i].name")
        local node_address=$(echo "$NODES_JSON" | jq -r ".[$i].address")
        local node_uuid=$(echo "$NODES_JSON" | jq -r ".[$i].uuid")
        local is_local=""
        
        if [[ "$node_address" == "172.17.0.1" ]] || [[ "$node_address" == "127.0.0.1" ]] || [[ "$node_address" == "localhost" ]]; then
            is_local=" $(t warp_node_local)"
        fi
        
        nodes_array+=("$node_uuid|$node_name - $node_address$is_local")
        ((i++))
    done
    
    echo
    echo -e "${BOLD_BLUE}$(t warp_select_nodes_title)${NC}"
    echo
    echo -e "${BOLD_GREEN}0)${NC} $(t warp_all_nodes)"
    
    i=0
    while [ $i -lt "$nodes_count" ]; do
        local node_info="${nodes_array[$i]}"
        local display_info="${node_info#*|}"
        echo -e "${BOLD_GREEN}$((i+1)))${NC} $display_info"
        ((i++))
    done
    
    echo
    read -p "$(t warp_select_node_prompt)" selection
    
    if ! [[ "$selection" =~ ^[0-9]+$ ]] || [ "$selection" -lt 0 ] || [ "$selection" -gt "$nodes_count" ]; then
        show_error "$(t warp_invalid_selection)"
        return 1
    fi
    
    if [ "$selection" -eq 0 ]; then
        i=0
        while [ $i -lt "$nodes_count" ]; do
            local node_uuid=$(echo "$NODES_JSON" | jq -r ".[$i].uuid")
            local node_address=$(echo "$NODES_JSON" | jq -r ".[$i].address")
            local node_name=$(echo "$NODES_JSON" | jq -r ".[$i].name")
            
            SELECTED_NODES+=("$node_uuid|$node_name")
            SELECTED_NODE_ADDRESSES+=("$node_address")
            
            if [[ "$node_address" == "172.17.0.1" ]] || [[ "$node_address" == "127.0.0.1" ]] || [[ "$node_address" == "localhost" ]]; then
                HAS_LOCAL_NODE=true
            fi
            ((i++))
        done
    else
        local node_index=$((selection-1))
        local node_uuid=$(echo "$NODES_JSON" | jq -r ".[$node_index].uuid")
        local node_address=$(echo "$NODES_JSON" | jq -r ".[$node_index].address")
        local node_name=$(echo "$NODES_JSON" | jq -r ".[$node_index].name")
        
        SELECTED_NODES+=("$node_uuid|$node_name")
        SELECTED_NODE_ADDRESSES+=("$node_address")
        
        if [[ "$node_address" == "172.17.0.1" ]] || [[ "$node_address" == "127.0.0.1" ]] || [[ "$node_address" == "localhost" ]]; then
            HAS_LOCAL_NODE=true
        fi
    fi
    
    return 0
}

update_profiles_for_selected_nodes() {
    local panel_url="127.0.0.1:3000"
    local temp_file=$(mktemp)
    
    make_api_request "GET" "http://$panel_url/api/config-profiles" "$PANEL_TOKEN" "$PANEL_DOMAIN" "" >"$temp_file" 2>&1 &
    spinner $! "$(t warp_getting_current_config)"
    local profiles_response=$(cat "$temp_file")
    rm -f "$temp_file"
    
    if [ -z "$profiles_response" ]; then
        show_error "$(t warp_failed_get_config)"
        return 1
    fi
    
    # Group selected nodes by their profile UUID
    local profile_groups=$(
        for node_info in "${SELECTED_NODES[@]}"; do
            local node_uuid="${node_info%%|*}"
            local node_name="${node_info#*|}"
            local node_data=$(echo "$NODES_JSON" | jq -r ".[] | select(.uuid == \"$node_uuid\")")
            local profile_uuid=$(echo "$node_data" | jq -r '.configProfile.activeConfigProfileUuid // empty')
            
            if [ -n "$profile_uuid" ] && [ "$profile_uuid" != "null" ]; then
                echo "$profile_uuid|$node_name"
            fi
        done | sort | jq -R -s -c 'split("\n") | map(select(length > 0) | split("|") | {profile: .[0], node: .[1]}) | group_by(.profile) | map({profile: .[0].profile, nodes: map(.node)})'
    )
    
    local total_profiles=$(echo "$profile_groups" | jq '. | length')
    if [ "$total_profiles" -eq 0 ]; then
        show_error "$(t warp_failed_get_config)"
        return 1
    fi
    
    show_info "$(t warp_found_profiles): $total_profiles"
    
    local profiles_updated=0
    UPDATED_PROFILES_INFO=()
    
    echo "$profile_groups" | jq -c '.[]' | while read -r group; do
        local profile_uuid=$(echo "$group" | jq -r '.profile')
        local node_names=$(echo "$group" | jq -r '.nodes | join(", ")')
        
        # Get profile configuration
        local current_config=$(echo "$profiles_response" | jq -r ".response.configProfiles[] | select(.uuid == \"$profile_uuid\") | .config" 2>/dev/null)
        
        if [ -z "$current_config" ] || [ "$current_config" = "null" ]; then
            show_error "$(t warp_failed_get_config) for profile $profile_uuid"
            continue
        fi
        
        # Get profile name
        local profile_name=$(echo "$profiles_response" | jq -r ".response.configProfiles[] | select(.uuid == \"$profile_uuid\") | .name // \"$profile_uuid\"" 2>/dev/null)
        
        # Check if WARP already configured in this profile
        if echo "$current_config" | jq -e '.outbounds[] | select(.tag == "warp-out")' >/dev/null 2>&1; then
            show_warning "$(t warp_already_configured) ($(t warp_profile): $profile_name, $(t warp_nodes_lowercase): $node_names)"
            continue
        fi
        
        # Add WARP outbound
        local warp_outbound=$(cat <<'EOF'
{
  "tag": "warp-out",
  "protocol": "freedom",
  "settings": {},
  "streamSettings": {
    "sockopt": {
      "interface": "warp",
      "tcpFastOpen": true
    }
  }
}
EOF
        )
        
        local updated_config=$(echo "$current_config" | jq --argjson warp_outbound "$warp_outbound" '.outbounds += [$warp_outbound]')
        
        if [ $? -ne 0 ]; then
            show_error "$(t warp_failed_update_config) for profile $profile_uuid"
            continue
        fi
        
        # Add WARP routing rules
        local warp_routing_rule=$(cat <<'EOF'
{
  "domain": [
    "ipinfo.io"
  ],
  "inboundTag": [
    "VLESS"
  ],
  "outboundTag": "warp-out"
}
EOF
        )
        
        # Ensure routing and rules exist before adding
        updated_config=$(echo "$updated_config" | jq 'if .routing == null then .routing = {} else . end')
        updated_config=$(echo "$updated_config" | jq 'if .routing.rules == null then .routing.rules = [] else . end')
        updated_config=$(echo "$updated_config" | jq --argjson warp_rule "$warp_routing_rule" '.routing.rules += [$warp_rule]')
        
        if [ $? -ne 0 ]; then
            show_error "$(t warp_failed_update_config) for profile $profile_uuid"
            continue
        fi
        
        # Update profile
        local update_data=$(jq -n --arg uuid "$profile_uuid" --argjson config "$updated_config" '{
            uuid: $uuid,
            config: $config
        }')
        
        local update_temp=$(mktemp)
        make_api_request "PATCH" "http://$panel_url/api/config-profiles" "$PANEL_TOKEN" "$PANEL_DOMAIN" "$update_data" >"$update_temp" 2>&1 &
        spinner $! "$(t warp_updating_config) ($node_names)"
        local update_response=$(cat "$update_temp")
        rm -f "$update_temp"
        
        if [ -z "$update_response" ]; then
            show_error "$(t warp_failed_update_config) for profile $profile_uuid"
            continue
        fi
        
        if echo "$update_response" | jq -e '.response.uuid' >/dev/null 2>&1; then
            ((profiles_updated++))
            # Store updated info in temp file to pass to parent shell
            echo "$node_names|$profile_name" >> /tmp/warp_updated_profiles.tmp
            show_success "$(t warp_profile_updated): $node_names"
        else
            show_error "$(t warp_failed_update_config) for profile $profile_uuid"
            echo "$(t api_response):"
            echo "$update_response"
        fi
    done
    
    # Read updated profiles info from temp file
    if [ -f /tmp/warp_updated_profiles.tmp ]; then
        while IFS='|' read -r nodes profile; do
            UPDATED_PROFILES_INFO+=("$nodes ($(t warp_profile): $profile)")
        done < /tmp/warp_updated_profiles.tmp
        rm -f /tmp/warp_updated_profiles.tmp
        
        if [ ${#UPDATED_PROFILES_INFO[@]} -gt 0 ]; then
            return 0
        fi
    fi
    
    return 1
}

install_docker_warp_native() {
    local warp_dir="/opt/docker-warp-native"
    
    mkdir -p "$warp_dir"
    
    show_info "$(t warp_docker_downloading)"
    if ! wget -q "https://raw.githubusercontent.com/xxphantom/docker-warp-native/refs/heads/main/docker-compose.yml" -O "$warp_dir/docker-compose.yml"; then
        show_error "$(t warp_docker_download_failed)"
        return 1
    fi
    
    cd "$warp_dir"
    show_info "$(t warp_docker_starting)"
    
    if ! docker compose up -d; then
        show_error "$(t warp_docker_start_failed)"
        return 1
    fi
    
    echo
    show_info "$(t warp_docker_logs)"
    docker compose logs -f -t --tail=20 &
    local log_pid=$!
    
    sleep 10
    kill $log_pid 2>/dev/null
    
    cd - >/dev/null
    return 0
}

show_warp_config_changes() {
    # Take updated profiles info as parameters
    local updated_profiles=("$@")
    
    clear
    echo -e "${BOLD_GREEN}$(t warp_docker_config_added)${NC}"
    echo
    
    # Show affected nodes and profiles
    if [ ${#updated_profiles[@]} -gt 0 ]; then
        echo -e "${BOLD_BLUE}$(t warp_affected_nodes_profiles):${NC}"
        echo
        for profile_info in "${updated_profiles[@]}"; do
            echo "  • $profile_info"
        done
        echo
    fi
    
    echo -e "${BOLD_BLUE}$(t warp_docker_outbound_added):${NC}"
    echo
    cat <<'EOF'
{
  "tag": "warp-out",
  "protocol": "freedom",
  "settings": {},
  "streamSettings": {
    "sockopt": {
      "interface": "warp",
      "tcpFastOpen": true
    }
  }
}
EOF
    echo
    echo -e "${BOLD_BLUE}$(t warp_docker_routing_added):${NC}"
    echo
    cat <<'EOF'
{
  "domain": [
    "ipinfo.io"
  ],
  "inboundTag": ["VLESS"],
  "outboundTag": "warp-out"
}
EOF
    echo
    echo -e "${YELLOW}$(t warp_docker_edit_domains)${NC}"
}

show_remote_nodes_warning() {
    local has_remote=false
    
    for addr in "${SELECTED_NODE_ADDRESSES[@]}"; do
        if [[ "$addr" != "172.17.0.1" ]] && [[ "$addr" != "127.0.0.1" ]] && [[ "$addr" != "localhost" ]]; then
            has_remote=true
            break
        fi
    done
    
    if [ "$has_remote" = true ]; then
        echo
        echo -e "${BOLD_RED}❗ $(t warp_remote_nodes_warning)${NC}"
        echo
        echo -e "${BLUE}$(t warp_docker_repo_link)${NC}"
        echo
    fi
}

add_warp_docker_integration() {
    clear
    echo -e "${BOLD_GREEN}$(t warp_docker_title)${NC}"
    echo -e "${BLUE}$(t warp_docker_subtitle)${NC}"
    echo
    
    if ! command -v docker &> /dev/null; then
        show_error "$(t warp_docker_no_docker)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 0
    fi
    
    local installation_type=$(check_installation_type)
    
    case "$installation_type" in
        "node-only")
            show_info "$(t warp_node_only_detected)"
            echo
            show_info "$(t warp_installing_container_only)"
            
            if ! install_docker_warp_native; then
                echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
                read -r
                return 0
            fi
            
            show_success "$(t warp_container_installed_node_only)"
            echo
            echo -e "${YELLOW}$(t warp_manual_config_needed)${NC}"
            echo -e "${BLUE}$(t warp_docker_repo_link)${NC}"
            echo
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            return 0
            ;;
            
        "panel-only"|"all-in-one")
            show_info "$(t warp_checking_installation)" "$ORANGE"
            if ! check_panel_installation_docker; then
                return 0
            fi
            
            if ! extract_panel_credentials_docker; then
                echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
                read -r
                return 0
            fi
            
            if ! authenticate_panel_docker; then
                echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
                read -r
                return 0
            fi
            
            if ! get_nodes_list; then
                echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
                read -r
                return 0
            fi
            
            if ! select_nodes_for_warp "$installation_type"; then
                echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
                read -r
                return 0
            fi
            
            show_info "$(t warp_config_will_update)"
            
            if [ "$HAS_LOCAL_NODE" = true ] || [ "$installation_type" = "all-in-one" ]; then
                if [ -d "/opt/docker-warp-native" ] && docker ps --format '{{.Names}}' | grep -q "docker-warp-native"; then
                    show_warning "$(t warp_docker_already_installed)"
                    
                    if prompt_yes_no "$(t warp_docker_reinstall)" "$YELLOW"; then
                        cd /opt/docker-warp-native
                        docker compose down
                        cd - >/dev/null
                        rm -rf /opt/docker-warp-native
                    else
                        show_info "$(t warp_docker_updating_config_only)"
                    fi
                fi
                
                if [ ! -d "/opt/docker-warp-native" ] || ! docker ps --format '{{.Names}}' | grep -q "docker-warp-native"; then
                    if ! install_docker_warp_native; then
                        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
                        read -r
                        return 0
                    fi
                fi
            fi
            
            show_info "$(t warp_updating_config)" "$ORANGE"
            if ! update_profiles_for_selected_nodes; then
                echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
                read -r
                return 0
            fi
            
            show_warp_config_changes "${UPDATED_PROFILES_INFO[@]}"
            
            show_remote_nodes_warning
            
            show_success "$(t warp_docker_success)"
            echo -e "${GREEN}$(t warp_docker_success_details)${NC}"
            echo -e "${GREEN}$(t warp_docker_config_updated)${NC}"
            echo
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            ;;
            
        *)
            show_error "$(t warp_panel_not_found)"
            echo -e "${YELLOW}$(t update_install_first)${NC}"
            echo
            echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
            read -r
            return 0
            ;;
    esac
}

# Including module: view-logs.sh


view_logs() {
    local dir=""
    local has_panel=false
    local has_node=false

    # Check what's installed
    [ -d "$REMNAWAVE_DIR" ] && has_panel=true
    [ -d "$LOCAL_REMNANODE_DIR" ] && has_node=true
    # Also check standalone node installation
    [ -d "$REMNANODE_DIR" ] && has_node=true

    # Nothing installed
    if [ "$has_panel" = false ] && [ "$has_node" = false ]; then
        echo
        show_error "$(t logs_dir_not_found)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 1
    fi

    # If both panel and node exist (all-in-one), show menu
    if [ "$has_panel" = true ] && [ -d "$LOCAL_REMNANODE_DIR" ]; then
        echo
        echo -e "${BOLD_GREEN}$(t logs_select_component)${NC}"
        echo
        echo -e "${GREEN}1.${NC} $(t logs_option_panel)"
        echo -e "${GREEN}2.${NC} $(t logs_option_node)"
        echo
        echo -e "${GREEN}0.${NC} $(t logs_option_back)"
        echo
        echo -ne "${BOLD_BLUE_MENU}$(t main_menu_select_option) ${NC}"
        read -r choice

        case $choice in
            1) dir="$REMNAWAVE_DIR" ;;
            2) dir="$LOCAL_REMNANODE_DIR" ;;
            0) return 0 ;;
            *) return 0 ;;
        esac
    elif [ "$has_panel" = true ]; then
        dir="$REMNAWAVE_DIR"
    elif [ -d "$REMNANODE_DIR" ]; then
        dir="$REMNANODE_DIR"
    fi

    cd "$dir"

    # Check if any containers are running
    if ! docker compose ps -q 2>/dev/null | grep -q .; then
        echo
        show_error "$(t logs_container_not_running)"
        echo -e "${BOLD_YELLOW}$(t prompt_enter_to_return)${NC}"
        read -r
        return 1
    fi

    echo
    show_info "$(t logs_viewing)" "$YELLOW"
    show_info "$(t logs_exit_hint)" "$ORANGE"
    echo

    docker compose logs -f -t
}

# Including module: full-auth.sh


generate_full_auth_secrets() {
    generate_panel_access_secret
    BASIC_AUTH_USER=$(generate_readable_login)
    BASIC_AUTH_PASSWORD=$(generate_secure_password 25)
}

save_credentials_full_auth() {
    CREDENTIALS_FILE="$REMNAWAVE_DIR/credentials.txt"
    echo "PANEL URL: https://$PANEL_DOMAIN/auth/login" >>"$CREDENTIALS_FILE"
    echo >>"$CREDENTIALS_FILE"
    echo "REMNAWAVE ADMIN USERNAME: $SUPERADMIN_USERNAME" >>"$CREDENTIALS_FILE"
    echo "REMNAWAVE ADMIN PASSWORD: $SUPERADMIN_PASSWORD" >>"$CREDENTIALS_FILE"
    echo >>"$CREDENTIALS_FILE"
    echo "BASIC AUTH USERNAME: $BASIC_AUTH_USER" >>"$CREDENTIALS_FILE"
    echo "BASIC AUTH PASSWORD: $BASIC_AUTH_PASSWORD" >>"$CREDENTIALS_FILE"
    echo >>"$CREDENTIALS_FILE"

    chmod 600 "$CREDENTIALS_FILE"
}

display_full_auth_results() {
    local installation_type="${1:-panel}"
    local panel_url="https://$PANEL_DOMAIN/auth/login"

    # Calculate width based on longest line
    local max_width=${#panel_url}
    if [ -n "$USER_SUBSCRIPTION_URL" ] && [ "$installation_type" = "all-in-one" ]; then
        if [ ${#USER_SUBSCRIPTION_URL} -gt $max_width ]; then
            max_width=${#USER_SUBSCRIPTION_URL}
        fi
    fi
    local effective_width=$((max_width + 3))
    local border_line=$(printf '─%.0s' $(seq 1 $effective_width))

    print_text_line() {
        local text="$1"
        local padding=$((effective_width - ${#text} - 1))
        echo -e "\033[1m│ $text$(printf '%*s' $padding)│\033[0m"
    }

    print_empty_line() {
        echo -e "\033[1m│$(printf '%*s' $effective_width)│\033[0m"
    }

    echo -e "\033[1m┌${border_line}┐\033[0m"

    print_text_line "$(t results_panel_url)"
    print_text_line "$panel_url"
    print_empty_line

    # Show subscription URL only for all-in-one installation
    if [ "$installation_type" = "all-in-one" ] && [ -n "$USER_SUBSCRIPTION_URL" ] && [ "$USER_SUBSCRIPTION_URL" != "null" ]; then
        print_text_line "$(t results_user_subscription_url)"
        print_text_line "$USER_SUBSCRIPTION_URL"
        print_empty_line
    fi

    print_text_line "$(t results_basic_auth_login) $BASIC_AUTH_USER"
    print_text_line "$(t results_basic_auth_password) $BASIC_AUTH_PASSWORD"
    print_empty_line
    print_text_line "$(t results_remnawave_admin_login) $SUPERADMIN_USERNAME"
    print_text_line "$(t results_remnawave_admin_password) $SUPERADMIN_PASSWORD"
    print_empty_line
    echo -e "\033[1m└${border_line}┘\033[0m"

    echo
    show_success "$(t success_credentials_saved) $CREDENTIALS_FILE"
    echo -e "${BOLD_BLUE}$(t info_installation_directory) ${NC}$REMNAWAVE_DIR/"
    echo

    # Show QR code for subscription URL if available
    if [ "$installation_type" = "all-in-one" ] && [ -n "$USER_SUBSCRIPTION_URL" ] && [ "$USER_SUBSCRIPTION_URL" != "null" ]; then
        generate_qr_code "$USER_SUBSCRIPTION_URL" "$(t qr_subscription_url)"
        echo
    fi

    cd ~

    echo -e "${BOLD_GREEN}$(t success_installation_complete)${NC}"
    read -r
}

# Including module: cookie-auth.sh

generate_cookie_auth_secrets() {
  generate_panel_access_secret
}

save_credentials_cookie_auth() {
  CREDENTIALS_FILE="$REMNAWAVE_DIR/credentials.txt"
  echo "PANEL URL: https://$PANEL_DOMAIN/auth/login?$PANEL_COOKIE_NAME=$PANEL_SECRET_KEY" >>"$CREDENTIALS_FILE"
  echo >>"$CREDENTIALS_FILE"
  echo "REMNAWAVE ADMIN USERNAME: $SUPERADMIN_USERNAME" >>"$CREDENTIALS_FILE"
  echo "REMNAWAVE ADMIN PASSWORD: $SUPERADMIN_PASSWORD" >>"$CREDENTIALS_FILE"

  chmod 600 "$CREDENTIALS_FILE"
}

display_cookie_auth_results() {
  local installation_type="${1:-panel}" # Default to panel if not specified
  local secure_panel_url="https://$PANEL_DOMAIN/auth/login?$PANEL_COOKIE_NAME=$PANEL_SECRET_KEY"

  # Calculate width based on longest line
  local max_width=${#secure_panel_url}
  if [ -n "$USER_SUBSCRIPTION_URL" ] && [ "$installation_type" = "all-in-one" ]; then
    if [ ${#USER_SUBSCRIPTION_URL} -gt $max_width ]; then
      max_width=${#USER_SUBSCRIPTION_URL}
    fi
  fi
  local effective_width=$((max_width + 3))
  local border_line=$(printf '─%.0s' $(seq 1 $effective_width))

  print_text_line() {
    local text="$1"
    local padding=$((effective_width - ${#text} - 1))
    echo -e "\033[1m│ $text$(printf '%*s' $padding)│\033[0m"
  }

  print_empty_line() {
    echo -e "\033[1m│$(printf '%*s' $effective_width)│\033[0m"
  }

  echo -e "\033[1m┌${border_line}┐\033[0m"

  print_text_line "$(t results_secure_login_link)"
  print_empty_line
  print_text_line "$secure_panel_url"
  print_empty_line

  # Show subscription URL only for all-in-one installation
  if [ "$installation_type" = "all-in-one" ] && [ -n "$USER_SUBSCRIPTION_URL" ] && [ "$USER_SUBSCRIPTION_URL" != "null" ]; then
    print_text_line "$(t results_user_subscription_url)"
    print_text_line "$USER_SUBSCRIPTION_URL"
    print_empty_line
  fi

  print_text_line "$(t results_admin_login) $SUPERADMIN_USERNAME"
  print_text_line "$(t results_admin_password) $SUPERADMIN_PASSWORD"
  print_empty_line
  echo -e "\033[1m└${border_line}┘\033[0m"

  echo
  show_success "$(t success_credentials_saved) $CREDENTIALS_FILE"
  echo -e "${BOLD_BLUE}$(t info_installation_directory) ${NC}$REMNAWAVE_DIR/"
  echo

  # Show QR code for subscription URL if available
  if [ "$installation_type" = "all-in-one" ] && [ -n "$USER_SUBSCRIPTION_URL" ] && [ "$USER_SUBSCRIPTION_URL" != "null" ]; then
    generate_qr_code "$USER_SUBSCRIPTION_URL" "$(t qr_subscription_url)"
    echo
  fi

  cd ~

  echo -e "${BOLD_GREEN}$(t success_installation_complete)${NC}"
  read -r
}

# Including module: subscription-page.sh

setup_remnawave-subscription-page() {
    local api_token="$1"

    mkdir -p "$SUBSCRIPTION_PAGE_DIR"

    cd "$SUBSCRIPTION_PAGE_DIR"

    cat >docker-compose.yml <<EOF
services:
    remnawave-subscription-page:
        image: remnawave/subscription-page:$REMNAWAVE_SUBPAGE_TAG
        container_name: remnawave-subscription-page
        hostname: remnawave-subscription-page
        restart: always
        environment:
            - REMNAWAVE_PANEL_URL=http://remnawave:3000
            - REMNAWAVE_API_TOKEN=$api_token
            - APP_PORT=3010
            - TRUST_PROXY=1
        ports:
            - '127.0.0.1:3010:3010'
        networks:
            - remnawave-network
        logging:
            driver: 'json-file'
            options:
                max-size: '100m'
                max-file: '5'

networks:
    remnawave-network:
        driver: bridge
        external: true
EOF

    create_makefile "$SUBSCRIPTION_PAGE_DIR"
}

# Including module: vless-config.sh


configure_vless_panel_only() {
    local panel_url="127.0.0.1:3000"
    local config_file="$REMNAWAVE_DIR/config.json"

    # Collect node host info
    NODE_HOST=$(simple_read_domain_or_ip "$(t vless_enter_node_host)" "$SELF_STEAL_DOMAIN")

    # Generate VLESS keys
    local keys_result=$(generate_vless_keys "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN")
    if [ $? -ne 0 ]; then
        return 1
    fi

    local private_key=$(echo "$keys_result" | cut -d':' -f1)

    generate_xray_config "$config_file" "$SELF_STEAL_DOMAIN" "127.0.0.1:$SELFSTEAL_PORT" "$private_key"

    # Read the generated config
    local xray_config=$(cat "$config_file")

    # Delete the first (default) profile before creating new one
    local profiles_response=$(get_config_profiles "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN")
    if [ -n "$profiles_response" ]; then
        # Get first profile UUID
        local default_profile_uuid=$(echo "$profiles_response" | jq -r '.response.configProfiles[0].uuid // empty' 2>/dev/null)
        
        if [ -n "$default_profile_uuid" ] && [ "$default_profile_uuid" != "null" ]; then
            # Delete the first profile
            delete_config_profile "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "$default_profile_uuid"
        fi
    fi

    # Create config profile
    local profile_result=$(create_config_profile "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "StealConfig" "$xray_config")
    if [ -z "$profile_result" ]; then
        return 1
    fi

    local profile_uuid=$(echo "$profile_result" | cut -d':' -f1)
    local inbound_uuid=$(echo "$profile_result" | cut -d':' -f2)

    # Create node entry in panel with config profile
    if ! create_node "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "$NODE_HOST" "$NODE_PORT" "$profile_uuid" "$inbound_uuid"; then
        return 1
    fi

    # Create host entry with new structure
    if ! create_host "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "$profile_uuid" "$inbound_uuid" "$SELF_STEAL_DOMAIN"; then
        return 1
    fi

    # Get squads and update with new inbound
    local squads_response=$(get_squads "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN")
    if [ -z "$squads_response" ]; then
        return 1
    fi

    # Get first squad UUID (в alpha версии может не быть squad'а с именем Default)
    local squad_uuid=$(echo "$squads_response" | jq -r '.response.internalSquads[0].uuid' 2>/dev/null)
    
    # Check if we found any squad
    if [ -z "$squad_uuid" ] || [ "$squad_uuid" = "null" ]; then
        echo -e "${BOLD_RED}Error: No squads found${NC}"
        echo "Squads response:"
        echo "$squads_response" | jq '.'
        return 1
    fi

    # Update squad with new inbound
    if ! update_squad "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "$squad_uuid" "$inbound_uuid"; then
        return 1
    fi

    # Create default user
    if ! create_user "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "remnawave" "$squad_uuid"; then
        return 1
    fi

    # Display public key for manual node setup
    local pubkey=$(get_public_key "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN")
    if [ -n "$pubkey" ]; then
        echo
        echo -e "${GREEN}$(t vless_public_key_required)${NC}"
        echo -e "${YELLOW}$(t vless_public_key_instruction)${NC}"
        echo
        echo -e "${BOLD_GREEN}$pubkey${NC}"
        echo
    fi
}

# Including module: setup.sh


generate_secrets_panel_only() {
    local auth_type=$1

    generate_secrets
    if [ "$auth_type" = "full" ]; then
        generate_full_auth_secrets
    else
        if [ "$auth_type" = "cookie" ]; then
            generate_cookie_auth_secrets
        fi
    fi
}

collect_selfsteal_domain_for_panel() {
    while true; do
        # 3 - true show_warning
        # 4 - false allow_cf_proxy
        # 5 - true expect_different_ip
        SELF_STEAL_DOMAIN=$(prompt_domain "$(t domain_selfsteal_prompt)" "$ORANGE" true false true)

        # Check that selfsteal domain is different from panel and subscription domains
        if check_domain_uniqueness "$SELF_STEAL_DOMAIN" "selfsteal" "$PANEL_DOMAIN" "$SUB_DOMAIN"; then
            break
        fi
        show_warning "$(t warning_enter_different_domain) selfsteal."
        echo
    done
}

collect_config_panel_only() {
    collect_telegram_config
    collect_domain_config
    collect_selfsteal_domain_for_panel

    # Use separate installation port collection
    if ! collect_ports_separate_installation; then
        return 1
    fi
}

save_and_display_panel_only() {
    local auth_type=$1

    if [ "$auth_type" = "cookie" ]; then
        save_credentials_cookie_auth
        display_cookie_auth_results "panel"
    else
        if [ "$auth_type" = "full" ]; then
            save_credentials_full_auth
            display_full_auth_results "panel"
        fi
    fi
}

install_panel_only() {
    local auth_type=$1

    # Validate auth type
    if [[ "$auth_type" != "cookie" && "$auth_type" != "full" ]]; then
        show_error "$(t panel_invalid_auth_type): $auth_type. $(t panel_auth_type_options)"
        return 1
    fi

    # Preparation
    if ! prepare_installation; then
        return 1
    fi

    select_web_server

    # Generate secrets
    generate_secrets_panel_only $auth_type

    # Collect configuration
    if ! collect_config_panel_only; then
        return 1
    fi

    setup_panel_docker_compose

    if ! setup_panel_environment; then
        return 1
    fi

    create_makefile "$REMNAWAVE_DIR"

    if ! setup_web_server_panel_only $auth_type; then
        return 1
    fi

    start_panel
    start_web_server
    wait_for_panel_certificates false

    # Register user and configure VLESS
    register_panel_user
    configure_vless_panel_only

    # Create API token and setup subscription page
    SUBSCRIPTION_API_TOKEN=$(create_api_token "127.0.0.1:3000" "$REG_TOKEN" "$PANEL_DOMAIN")
    if [ -z "$SUBSCRIPTION_API_TOKEN" ]; then
        show_error "$(t api_failed_create_token)"
        exit 1
    fi
    setup_remnawave-subscription-page "$SUBSCRIPTION_API_TOKEN"
    start_subscription_page

    # Save credentials and display results
    save_and_display_panel_only $auth_type
}

# Including module: selfsteal.sh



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

# Including module: node.sh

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

# Including module: vless-config.sh


configure_vless_all_in_one() {
    local panel_url="127.0.0.1:3000"
    local config_file="$REMNAWAVE_DIR/config.json"
    local node_host="172.17.0.1"  # Docker bridge IP
    
    # Generate VLESS keys
    local keys_result=$(generate_vless_keys "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN")
    if [ $? -ne 0 ]; then
        return 1
    fi
    
    local private_key=$(echo "$keys_result" | cut -d':' -f1)
    
    generate_xray_config "$config_file" "$SELF_STEAL_DOMAIN" "127.0.0.1:$SELFSTEAL_PORT" "$private_key"
    
    # Read the generated config
    local xray_config=$(cat "$config_file")
    
    # Delete the first (default) profile before creating new one
    local profiles_response=$(get_config_profiles "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN")
    if [ -n "$profiles_response" ]; then
        # Get first profile UUID
        local default_profile_uuid=$(echo "$profiles_response" | jq -r '.response.configProfiles[0].uuid // empty' 2>/dev/null)
        
        if [ -n "$default_profile_uuid" ] && [ "$default_profile_uuid" != "null" ]; then
            # Delete the first profile
            delete_config_profile "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "$default_profile_uuid"
        fi
    fi
    
    # Create config profile
    local profile_result=$(create_config_profile "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "StealConfig" "$xray_config")
    if [ -z "$profile_result" ]; then
        return 1
    fi
    
    local profile_uuid=$(echo "$profile_result" | cut -d':' -f1)
    local inbound_uuid=$(echo "$profile_result" | cut -d':' -f2)
    
    # Create node entry in panel with config profile
    if ! create_node "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "$node_host" "$NODE_PORT" "$profile_uuid" "$inbound_uuid"; then
        return 1
    fi
    
    # Create host entry with new structure
    if ! create_host "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "$profile_uuid" "$inbound_uuid" "$SELF_STEAL_DOMAIN"; then
        return 1
    fi
    
    # Get squads and update with new inbound
    local squads_response=$(get_squads "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN")
    if [ -z "$squads_response" ]; then
        return 1
    fi
    
    # Get first squad UUID (в alpha версии может не быть squad'а с именем Default)
    local squad_uuid=$(echo "$squads_response" | jq -r '.response.internalSquads[0].uuid' 2>/dev/null)
    
    # Check if we found any squad
    if [ -z "$squad_uuid" ] || [ "$squad_uuid" = "null" ]; then
        echo -e "${BOLD_RED}Error: No squads found${NC}"
        echo "Squads response:"
        echo "$squads_response" | jq '.'
        return 1
    fi
    
    # Update squad with new inbound
    if ! update_squad "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "$squad_uuid" "$inbound_uuid"; then
        return 1
    fi

    # Create default user
    if ! create_user "$panel_url" "$REG_TOKEN" "$PANEL_DOMAIN" "remnawave" "$squad_uuid"; then
        return 1
    fi
}



# Including module: setup-node.sh


setup_node_all_in_one() {
    local panel_url=$1
    local token=$2
    local node_port=$3

    mkdir -p "$LOCAL_REMNANODE_DIR"
    cd "$LOCAL_REMNANODE_DIR"

    local pubkey=$(get_public_key "$panel_url" "$token" "$PANEL_DOMAIN")

    if [ -z "$pubkey" ]; then
        return 1
    fi

    cat >docker-compose.yml <<EOF
services:
    remnanode:
        image: remnawave/node:$REMNAWAVE_NODE_TAG
        container_name: remnanode
        hostname: remnanode
        restart: always
        cap_add:
            - NET_ADMIN
        ulimits:
            nofile:
                soft: 1048576
                hard: 1048576
        environment:
            - NODE_PORT=$node_port
            - SECRET_KEY=$pubkey
        volumes:
            - /dev/shm:/dev/shm
            - /var/log/remnanode:/var/log/remnanode
        network_mode: host
        logging:
            driver: 'json-file'
            options:
                max-size: '100m'
                max-file: '5'
EOF

    create_makefile "$LOCAL_REMNANODE_DIR"

    setup_node_log_rotation
}

start_node_all_in_one() {
    if ! wait_for_web_server 30; then
        exit 1
    fi

    if ! start_container "$LOCAL_REMNANODE_DIR" "Remnawave Node"; then
        show_error "$(t services_installation_stopped)"
        exit 1
    fi
}

setup_and_start_all_in_one_node() {
    setup_node_all_in_one "127.0.0.1:3000" "$REG_TOKEN" "$NODE_PORT"
    start_node_all_in_one
}

# Including module: setup.sh


generate_secrets_all_in_one() {
    local auth_type=$1

    generate_secrets
    if [ "$auth_type" = "full" ]; then
        generate_full_auth_secrets
    else
        if [ "$auth_type" = "cookie" ]; then
            generate_cookie_auth_secrets
        fi
    fi
}

save_credentials_all_in_one() {
    local auth_type=$1

    if [ "$auth_type" = "full" ]; then
        save_credentials_full_auth
    else
        if [ "$auth_type" = "cookie" ]; then
            save_credentials_cookie_auth
        fi
    fi
}

display_results_all_in_one() {
    local auth_type=$1

    if [ "$auth_type" = "full" ]; then
        display_full_auth_results "all-in-one"
    else
        if [ "$auth_type" = "cookie" ]; then
            display_cookie_auth_results "all-in-one"
        fi
    fi
}

collect_selfsteal_domain_for_all_in_one() {
    while true; do
        # 3 - true show_warning
        # 4 - false allow_cf_proxy
        # 5 - false expect_different_ip
        SELF_STEAL_DOMAIN=$(prompt_domain "$(t domain_selfsteal_prompt)" "$ORANGE" true false false)

        # Check that selfsteal domain is different from panel and subscription domains
        if check_domain_uniqueness "$SELF_STEAL_DOMAIN" "selfsteal" "$PANEL_DOMAIN" "$SUB_DOMAIN"; then
            break
        fi
        show_warning "$(t warning_enter_different_domain) selfsteal."
        echo
    done
}

install_remnawave_all_in_one() {
    local auth_type=$1

    if ! prepare_installation "qrencode"; then
        return 1
    fi

    select_web_server

    generate_secrets_all_in_one $auth_type

    collect_telegram_config
    collect_domain_config
    collect_selfsteal_domain_for_all_in_one

    collect_ports_all_in_one

    allow_ufw_node_port_from_panel

    setup_panel_docker_compose

    if ! setup_panel_environment; then
        return 1
    fi

    create_makefile "$REMNAWAVE_DIR"

    if ! setup_web_server_all_in_one $auth_type; then
        return 1
    fi

    start_panel

    start_web_server
    wait_for_panel_certificates true

    register_panel_user
    configure_vless_all_in_one

    # Create API token and setup subscription page
    SUBSCRIPTION_API_TOKEN=$(create_api_token "127.0.0.1:3000" "$REG_TOKEN" "$PANEL_DOMAIN")
    if [ -z "$SUBSCRIPTION_API_TOKEN" ]; then
        show_error "$(t api_failed_create_token)"
        exit 1
    fi
    setup_remnawave-subscription-page "$SUBSCRIPTION_API_TOKEN"
    start_subscription_page

    setup_and_start_all_in_one_node

    save_credentials_all_in_one $auth_type

    display_results_all_in_one $auth_type
}


if [ "$(id -u)" -ne 0 ]; then
    echo "$(t error_root_required)"
    exit 1
fi

clear


is_all_in_one_installation() {
    [ -d "$REMNAWAVE_DIR" ] && [ -d "$LOCAL_REMNANODE_DIR" ]
}

build_main_menu() {
    MENU_ITEMS=()
    declare -gA MENU_ACTIONS

    local n=1

    MENU_ITEMS+=("$n:$(t main_menu_install_components)")
    MENU_ACTIONS[$n]="install"
    ((n++))

    MENU_ITEMS+=("separator")

    MENU_ITEMS+=("$n:$(t main_menu_update_components)")
    MENU_ACTIONS[$n]="update"
    ((n++))

    MENU_ITEMS+=("$n:$(t main_menu_restart_panel)")
    MENU_ACTIONS[$n]="restart"
    ((n++))

    MENU_ITEMS+=("$n:$(t main_menu_remove_panel)")
    MENU_ACTIONS[$n]="remove"
    ((n++))

    MENU_ITEMS+=("$n:$(t main_menu_rescue_cli)")
    MENU_ACTIONS[$n]="cli"
    ((n++))

    MENU_ITEMS+=("$n:$(t main_menu_show_credentials)")
    MENU_ACTIONS[$n]="credentials"
    ((n++))

    MENU_ITEMS+=("$n:$(t main_menu_view_logs)")
    MENU_ACTIONS[$n]="logs"
    ((n++))

    # Show emergency panel access only for all-in-one installation
    if is_all_in_one_installation; then
        MENU_ITEMS+=("$n:$(t main_menu_panel_access)")
        MENU_ACTIONS[$n]="panel_access"
        ((n++))
    fi

    MENU_ITEMS+=("separator")

    MENU_ITEMS+=("$n:$(get_bbr_menu_text)")
    MENU_ACTIONS[$n]="bbr"
    ((n++))

    MENU_ITEMS+=("$n:$(t main_menu_warp_integration)")
    MENU_ACTIONS[$n]="warp"
    ((n++))
}

show_main_menu() {
    build_main_menu

    clear
    echo -e "${BOLD_GREEN}$(t main_menu_title)${VERSION}${NC}"
    echo -e "${GREEN}$(t main_menu_script_branch)${NC} ${BLUE}$INSTALLER_BRANCH${NC} | ${GREEN}$(t main_menu_panel_branch)${NC} ${BLUE}$REMNAWAVE_BRANCH${NC}"
    echo

    for item in "${MENU_ITEMS[@]}"; do
        if [ "$item" = "separator" ]; then
            echo
        else
            local num="${item%%:*}"
            local text="${item#*:}"
            echo -e "${GREEN}${num}.${NC} ${text}"
        fi
    done

    echo
    echo -e "${GREEN}0.${NC} $(t main_menu_exit)"
    echo
    echo -ne "${BOLD_BLUE_MENU}$(t main_menu_select_option) ${NC}"
}

show_installation_menu() {
    clear
    echo -e "${BOLD_GREEN}$(t install_menu_title)${NC}"
    echo
    echo -e "${YELLOW}$(t install_menu_panel_only)${NC}"
    echo -e "${GREEN}1.${NC} $(t install_menu_panel_full_security)"
    echo -e "${GREEN}2.${NC} $(t install_menu_panel_simple_security)"
    echo
    echo -e "${YELLOW}$(t install_menu_node_only)${NC}"
    echo -e "${GREEN}3.${NC} $(t install_menu_node_separate)"
    echo
    echo -e "${YELLOW}$(t install_menu_all_in_one)${NC}"
    echo -e "${GREEN}4.${NC} $(t install_menu_panel_node_full)"
    echo -e "${GREEN}5.${NC} $(t install_menu_panel_node_simple)"
    echo
    echo -e "${GREEN}0.${NC} $(t install_menu_back)"
    echo
    echo -ne "${BOLD_BLUE_MENU}$(t main_menu_select_option) ${NC}"
}

handle_installation_menu() {
    while true; do
        show_installation_menu
        read choice

        case $choice in
        1)
            install_panel_only "full"
            ;;
        2)
            install_panel_only "cookie"
            ;;
        3)
            setup_node
            ;;
        4)
            install_remnawave_all_in_one "full"
            ;;
        5)
            install_remnawave_all_in_one "cookie"
            ;;
        0)
            return
            ;;
        *)
            clear
            echo -e "${BOLD_RED}$(t error_invalid_choice)${NC}"
            sleep 1
            ;;
        esac
    done
}

main() {
    while true; do
        show_main_menu
        read -r choice

        if [ "$choice" = "0" ]; then
            echo "$(t exiting)"
            break
        fi

        if [[ -z "$choice" || ! "$choice" =~ ^[0-9]+$ ]]; then
            clear
            echo -e "${BOLD_RED}$(t error_invalid_choice)${NC}"
            sleep 1
            continue
        fi

        local action="${MENU_ACTIONS[$choice]:-}"

        case "$action" in
        install)
            handle_installation_menu
            ;;
        update)
            handle_update_menu
            ;;
        restart)
            restart_panel
            ;;
        remove)
            remove_previous_installation true
            ;;
        cli)
            run_remnawave_cli
            ;;
        credentials)
            show_panel_credentials
            ;;
        logs)
            view_logs
            ;;
        panel_access)
            manage_panel_access
            ;;
        bbr)
            toggle_bbr
            ;;
        warp)
            add_warp_docker_integration
            ;;
        *)
            clear
            echo -e "${BOLD_RED}$(t error_invalid_choice)${NC}"
            sleep 1
            ;;
        esac
    done
}

main
