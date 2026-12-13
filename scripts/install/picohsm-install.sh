#!/usr/bin/env bash
cs_container_header

msg_info "Installing PicoHSM dependencies"
pkg_install openssh-server usbutils pcscd pcsc-tools opensc libccid p11-kit p11-kit-modules

install -d -m 700 /root/.ssh
install -d -m 755 /etc/ssh/sshd_config.d

cat >/etc/ssh/sshd_config.d/00-root-login.conf <<'EOF'
PermitRootLogin prohibit-password
PubkeyAuthentication yes
PasswordAuthentication no
EOF

ssh-keygen -A
sshd -t

systemctl enable --now pcscd.socket
systemctl enable --now ssh
systemctl restart ssh

msg_ok "Configured OpenSC, PC/SC, p11-kit, and root public-key SSH access"

p11-kit list-modules
opensc-tool -l

cs_container_footer
