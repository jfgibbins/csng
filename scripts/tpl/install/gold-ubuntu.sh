#!/usr/bin/env bash
export LANG=C.UTF-8
source /dev/stdin <<< "$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check

# Configure template policy before updating or installing packages.
msg_info "Preventing snapd installation"
install -d -m 0755 /etc/apt/preferences.d
cat > /etc/apt/preferences.d/no-snapd.pref <<'SNAP_PIN'
Package: snapd snapd-* snap-confine
Pin: version *
Pin-Priority: -1
SNAP_PIN
msg_ok "Prevented snapd installation"

msg_info "Configuring package documentation and locale exclusions"
install -d -m 0755 /etc/dpkg/dpkg.cfg.d
cat > /etc/dpkg/dpkg.cfg.d/01-slim-template <<'DPKG_CFG'
path-exclude=/usr/share/doc/*
path-exclude=/usr/share/man/*
path-exclude=/usr/share/groff/*
path-exclude=/usr/share/info/*
path-exclude=/usr/share/lintian/*
path-exclude=/usr/share/locale/*
path-include=/usr/share/locale/en*
path-exclude=/usr/share/locale-langpack/*
path-include=/usr/share/locale-langpack/en*
DPKG_CFG
msg_ok "Configured package documentation and locale exclusions"

# These APT defaults also apply to packages installed in CTs cloned from this template.
msg_info "Configuring lean APT defaults"
cat > /etc/apt/apt.conf.d/99slim-template <<'APT_CFG'
APT::Install-Recommends "false";
APT::Install-Suggests "false";
Acquire::Languages "none";
APT_CFG
msg_ok "Configured lean APT defaults"

#http_proxy="http://10.0.0.41:3142" https_proxy="http://10.0.0.41:3142" update_os
update_os
motd_ssh
customize

msg_info "Installing standard template utilities"
TEMPLATE_INSTALL_PACKAGES=(
	bash-completion
    ca-certificates
	openssl
    curl
    nano
    net-tools
    wget
	auto-apt-proxy
	avahi-utils
	jq
	yq
	ripgrep
)
$STD apt-get install -y --no-install-recommends "${TEMPLATE_INSTALL_PACKAGES[@]}"
msg_ok "Installed standard template utilities"

for file in /etc/skel/.bashrc /root/.bashrc; do
    [[ -f "$file" ]] || continue

    if grep -qF '#if [ -f /etc/bash_completion ]' "$file"; then
        sed -i \
            -e 's/^#if \[ -f \/etc\/bash_completion \]/if [ -f \/etc\/bash_completion ]/' \
            -e 's/^#    \. \/etc\/bash_completion/    . \/etc\/bash_completion/' \
            -e 's/^#fi$/fi/' \
            "$file"
    elif ! grep -qF '. /etc/bash_completion' "$file"; then
        cat >> "$file" <<'EOF'

# Enable bash completion
if [ -f /etc/bash_completion ] && ! shopt -oq posix; then
    . /etc/bash_completion
fi
EOF
    fi
done

# Fix .profile files to force loading of .bashrc under 'pct enter'
for profile in /etc/skel/.profile /root/.profile; do
    [[ -f "$profile" ]] || continue
    
    if ! grep -qF '. "$HOME/.bashrc"' "$profile" && ! grep -qF '. ~/.bashrc' "$profile"; then
        cat >> "$profile" <<'EOF'

# Force reading of bashrc for non-login shells like pct enter
if [ -n "$BASH_VERSION" ] && [ -f "$HOME/.bashrc" ]; then
    . "$HOME/.bashrc"
fi
EOF
    fi
done

msg_info "Generating the en_US.UTF-8 locale"
printf 'en_US.UTF-8 UTF-8\n' > /etc/locale.gen
if LOCALE_GEN_OUTPUT="$(locale-gen --purge 2>&1)"; then
    :
else
    printf "%s\n" "$LOCALE_GEN_OUTPUT" >&2
    msg_error "Failed to generate en_US.UTF-8"
    exit 1
fi
if ! LC_ALL=en_US.UTF-8 locale charmap >/dev/null 2>&1; then
    printf "%s\n" "$LOCALE_GEN_OUTPUT" >&2
    msg_error "en_US.UTF-8 was not generated; refusing to set an unavailable default locale"
    exit 1
fi
unset LOCALE_GEN_OUTPUT
install -d -m 0755 /etc/default
printf 'LANG=en_US.UTF-8\n' > /etc/default/locale
msg_ok "Generated en_US.UTF-8 and set it as the default locale"

msg_info "Checking installed optional packages"
TEMPLATE_REMOVE_PACKAGES=(
    chrony
    python3-commandnotfound
    ubuntu-pro-client-l10n
    console-setup
    console-setup-linux
    dmidecode
    dosfstools
    eject
    ethtool
    ftp
    friendly-recovery
    groff-base
    hdparm
    ibverbs-providers
    inetutils-telnet
    info
    install-info
    iputils-tracepath
    iso-codes
    kbd
    keyboard-configuration
    lshw
    man-db
    manpages
    mc
    mc-data
    mtr-tiny
    ntfs-3g
    numactl
    parted
    pci.ids
    pciutils
    postfix
    screen
    snapd
    strace
    sysstat
    tcpdump
    tnftp
    trace-cmd
    ufw
    usb.ids
    usbutils
    vim-common
    vim-runtime
    vim-tiny
    xauth
    xdg-user-dirs
    xkb-data
)
TEMPLATE_INSTALLED_REMOVE_PACKAGES=()
for package in "${TEMPLATE_REMOVE_PACKAGES[@]}"; do
    if dpkg-query -W -f='${db:Status-Abbrev}' "$package" 2>/dev/null | grep -q '^ii'; then
        TEMPLATE_INSTALLED_REMOVE_PACKAGES+=("$package")
    fi
done
if ((${#TEMPLATE_INSTALLED_REMOVE_PACKAGES[@]})); then
    msg_ok "Found optional packages to remove"
    msg_info "Purging optional packages: ${TEMPLATE_INSTALLED_REMOVE_PACKAGES[*]}"
    $STD apt-get purge -y --no-install-recommends "${TEMPLATE_INSTALLED_REMOVE_PACKAGES[@]}"
    msg_ok "Purged optional packages"
else
    msg_ok "No optional packages were installed"
fi

if dpkg-query -W -f='${db:Status-Abbrev}' locales 2>/dev/null | grep -q '^ii'; then
    $STD apt-mark manual locales
fi
msg_info "Removing unused package dependencies"
$STD apt-get autoremove --purge -y
msg_ok "Removed unused package dependencies"

msg_info "Removing existing documentation and non-English translations"
if [[ -d /usr/share/doc ]]; then
    find /usr/share/doc -type f -delete
    find /usr/share/doc -mindepth 1 -type d -empty -delete
fi
for locale_dir in /usr/share/locale /usr/share/locale-langpack; do
    if [[ -d "$locale_dir" ]]; then
        find "$locale_dir" -mindepth 1 -maxdepth 1 -type d \
            ! -name en ! -name 'en_*' -exec rm -rf -- {} +
    fi
done
rm -rf /usr/share/man/* /usr/share/groff/* /usr/share/info/* /var/cache/man/*
msg_ok "Removed existing documentation and non-English translations"

msg_info "Cleaning APT package cache"
$STD apt-get clean
msg_ok "Cleaned APT package cache"

msg_info "Removing package indexes and stale dpkg metadata"
rm -rf /var/cache/apt/*.bin
if [[ -f /var/lib/dpkg/available ]]; then
    truncate -s 0 /var/lib/dpkg/available
fi
msg_ok "Removed package indexes and stale dpkg metadata"

msg_info "Clearing logs and transient container state"
find /var/log -type f -exec truncate -s 0 {} +
rm -rf /var/log/*.gz /var/log/*.[0-9] /var/log/dist-upgrade
rm -rf /tmp/* /var/tmp/*
rm -rf /var/lib/NetworkManager/* /var/lib/dhcp/* /run/udev/data/*
msg_ok "Cleared logs and transient container state"

msg_info "Clearing machine and SSH host identity"
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
ln -sf /etc/machine-id /var/lib/dbus/machine-id
rm -f /etc/ssh/ssh_host_*_key*
msg_ok "Cleared machine and SSH host identity"

msg_info "Clearing root shell history"
rm -f /root/.bash_history
unset HISTFILE
msg_ok "Cleared root shell history"
history -c && exit
