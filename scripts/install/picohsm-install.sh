#!/usr/bin/env bash
cs_container_header

msg_info "Installing PicoHSM dependencies"
pkg_install openssh-server usbutils pcscd pcsc-tools opensc libccid p11-kit p11-kit-modules

install -d -m 755 /etc/pkcs11/modules
cat >/etc/pkcs11/modules/opensc.module <<'EOF'
module: opensc-pkcs11.so
critical: yes
EOF

install -d -m 700 /root/.ssh

cat >/etc/ssh/sshd_config.d/00-root-login.conf <<'EOF'
PermitRootLogin yes
PubkeyAuthentication yes
PasswordAuthentication yes
EOF

sshd -t
systemctl enable --now pcscd.socket
systemctl enable --now ssh
systemctl restart ssh

msg_ok "Configured OpenSC PKCS#11 and root SSH access"

p11-kit list-modules

cs_container_footer
