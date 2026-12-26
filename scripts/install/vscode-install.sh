#!/usr/bin/env bash
cs_container_header

# SSH
msg_separator "VS Code Server"

# Create admin user
create_admin_account jfgibbins 1000 "Administrator user account"

chown -R jfgibbins:jfgibbins /home/jfgibbins/.

printf 'jfgibbins:%s\n' "$CSNG_ADMIN_PASSWORD" | chpasswd

# Install SSH server and client
pkg_install openssh-server openssh-client sshpass

# Enable SSH access
systemctl enable --now ssh

cs_container_footer
