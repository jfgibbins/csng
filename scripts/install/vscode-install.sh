#!/usr/bin/env bash
cs_container_header

# SSH
msg_separator "VS Code Server"

# Create admin user
if ! id jfgibbins &> /dev/null; then
	useradd -m -s /bin/bash jfgibbins
fi

# chown -R jfgibbins:jfgibbins /home/jfgibbins/.

printf 'jfgibbins:%s\n' "$CSNG_ADMIN_PASSWORD" | chpasswd
usermod -aG sudo jfgibbins

echo 'jfgibbins ALL=(ALL) NOPASSWD: ALL' | tee /etc/sudoers.d/jfgibbins > /dev/null
chmod 440 /etc/sudoers.d/jfgibbins

# Install SSH server and client
pkg_install openssh-server openssh-client sshpass git shfmt shellcheck procps

# Enable SSH access
systemctl enable --now ssh

cs_container_footer
