on 499
sudo apt update
sudo apt install -y \
	openssh-server \
	usbutils \
	pcscd \
	pcsc-tools \
	opensc \
	libccid \
	p11-kit

sudo systemctl enable --now ssh pcscd.socket

sudo tee /etc/polkit-1/rules.d/50-picohsm.rules > /dev/null << 'EOF'
polkit.addRule(function(action, subject) {
    if (subject.user == "ucm" &&
        (action.id == "org.debian.pcsc-lite.access_pcsc" ||
         action.id == "org.debian.pcsc-lite.access_card")) {
        return polkit.Result.YES;
    }
});
EOF

sudo chmod 644 /etc/polkit-1/rules.d/50-picohsm.rules
sudo systemctl restart polkit.service

sudo tee /etc/ssh/sshd_config.d/00-picohsm-bootstrap.conf > /dev/null << 'EOF'
PubkeyAuthentication yes
PasswordAuthentication yes
KbdInteractiveAuthentication no
UsePAM yes
AllowUsers ucm
EOF

sudo sshd -t &&
	sudo systemctl daemon-reload &&
	sudo systemctl restart ssh.socket

on 480

apt install -y sshpass

sudo -u ucm bash << 'EOF'
set -euo pipefail

VM=10.0.4.99
KEY=/opt/ucm/.ssh/id_ed25519
SSH_DIR=/opt/ucm/.ssh
KNOWN_HOSTS="$SSH_DIR/known_hosts"

test -r "$KEY"
test -r "$KEY.pub"

echo "=== Retrieve new picohsm VM host key ==="
ssh-keygen -R "$VM" -f "$KNOWN_HOSTS" >/dev/null 2>&1 || true
ssh-keyscan -H "$VM" 2>/dev/null > "$KNOWN_HOSTS"
test -s "$KNOWN_HOSTS"
chmod 600 "$KNOWN_HOSTS"

SSH_OPTIONS=(
  -o StrictHostKeyChecking=yes
  -o UserKnownHostsFile="$KNOWN_HOSTS"
  -o GlobalKnownHostsFile=/dev/null
)

echo "=== Install UCM public key on picohsm ==="
ssh-copy-id \
  -i "$KEY.pub" \
  "${SSH_OPTIONS[@]}" \
  -o PreferredAuthentications=password \
  -o PubkeyAuthentication=no \
  "ucm@$VM"

echo "=== Verify key-based SSH and remote PKCS#11 module ==="
ssh \
  -i "$KEY" \
  -o IdentitiesOnly=yes \
  -o BatchMode=yes \
  "${SSH_OPTIONS[@]}" \
  "ucm@$VM" \
  'id; command -v p11-kit; test -r /usr/lib/x86_64-linux-gnu/pkcs11/opensc-pkcs11.so && echo "Remote PKCS#11 endpoint ready"'

EOF

echo "=== Configure remote PicoHSM module ==="
cat > /etc/pkcs11/modules/picohsm.module << 'EOF'
module: opensc-pkcs11.so
remote: |ssh -T -oBatchMode=yes ucm@10.0.4.99 p11-kit remote /usr/lib/x86_64-linux-gnu/pkcs11/opensc-pkcs11.so
EOF

echo "=== Move old backup outside module directory ==="
if [ -f /etc/pkcs11/modules/picohsm.module.bak ]; then
	mv /etc/pkcs11/modules/picohsm.module.bak /etc/pkcs11/picohsm.module.bak
fi

echo "=== Enumerate remote PicoHSM ==="
sudo -u ucm pkcs11-tool \
	--module /usr/lib/x86_64-linux-gnu/p11-kit-proxy.so \
	-L
