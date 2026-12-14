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
(
	set -Eeuo pipefail

	VM=10.0.4.99
	KEY=/opt/ucm/.ssh/id_ed25519
	SSH_DIR=/opt/ucm/.ssh
	KNOWN_HOSTS="$SSH_DIR/known_hosts"
	MODULE_DIR=/etc/pkcs11/modules
	MODULE_FILE="$MODULE_DIR/picohsm.module"
	REMOTE_MODULE=/usr/lib/x86_64-linux-gnu/pkcs11/opensc-pkcs11.so
	PROXY_MODULE=/usr/lib/x86_64-linux-gnu/p11-kit-proxy.so

	tmp=$(mktemp -d)
	trap 'rm -rf "$tmp"; unset CLOUD_INIT_PASSWORD SSHPASS' EXIT

	echo "=== Check CT480 prerequisites ==="

	id ucm > /dev/null
	command -v ssh-keyscan > /dev/null
	command -v ssh-copy-id > /dev/null
	command -v sudo > /dev/null
	command -v pkcs11-tool > /dev/null

	command -v sshpass > /dev/null || {
		echo "=== Install sshpass ==="
		apt-get update
		apt-get install -y sshpass
	}

	if ! sudo -u ucm test -r "$KEY" ||
		! sudo -u ucm test -r "$KEY.pub"; then
		echo "ERROR: UCM SSH key or public key is not readable by ucm."
		false
	fi

	echo "=== Prepare UCM SSH directory ==="

	install -d -o ucm -g ucm -m 0700 "$SSH_DIR"

	echo "=== Retrieve picohsm VM host keys ==="

	if ! ssh-keyscan -T 10 -H "$VM" 2>&1 |
		awk '$2 ~ /^(ssh-|ecdsa-|sk-)/' > "$tmp/known_hosts"; then
		echo "ERROR: SSH host-key scan failed."
		false
	fi

	if [[ ! -s "$tmp/known_hosts" ]]; then
		echo "ERROR: No SSH host keys retrieved from $VM."
		false
	fi

	install -o ucm -g ucm -m 0600 \
		"$tmp/known_hosts" "$KNOWN_HOSTS"

	SSH_OPTIONS=(
		-o StrictHostKeyChecking=yes
		-o UserKnownHostsFile="$KNOWN_HOSTS"
		-o GlobalKnownHostsFile=/dev/null
		-o ConnectTimeout=10
	)

	echo "=== Enter VM499 Cloud-Init password ==="

	read -rsp "Cloud-Init password: " CLOUD_INIT_PASSWORD
	echo

	if [[ -z "$CLOUD_INIT_PASSWORD" ]]; then
		echo "ERROR: Empty password."
		false
	fi

	echo "=== Install UCM public key on picohsm ==="

	if ! sudo -u ucm env \
		HOME=/opt/ucm \
		SSHPASS="$CLOUD_INIT_PASSWORD" \
		sshpass -e ssh-copy-id \
		-i "$KEY.pub" \
		"${SSH_OPTIONS[@]}" \
		-o PreferredAuthentications=password \
		-o PubkeyAuthentication=no \
		"ucm@$VM"; then
		echo "ERROR: Public-key installation failed."
		false
	fi

	unset CLOUD_INIT_PASSWORD

	echo "=== Verify key-based SSH authentication ==="

	sudo -u ucm ssh \
		-i "$KEY" \
		-o IdentitiesOnly=yes \
		-o BatchMode=yes \
		"${SSH_OPTIONS[@]}" \
		"ucm@$VM" \
		"id &&
		 command -v p11-kit &&
		 test -r '$REMOTE_MODULE' &&
		 lsusb -d 2e8a:10fd &&
		 opensc-tool -l &&
		 systemctl is-active pcscd.socket &&
		 echo 'Remote PicoHSM endpoint ready'"

	echo "=== Configure remote PicoHSM module ==="

	install -d -m 0755 "$MODULE_DIR"

	cat > "$tmp/picohsm.module" << EOF
module: opensc-pkcs11.so
remote: |ssh -T -i $KEY -oIdentitiesOnly=yes -oBatchMode=yes -oStrictHostKeyChecking=yes -oUserKnownHostsFile=$KNOWN_HOSTS -oGlobalKnownHostsFile=/dev/null ucm@$VM p11-kit remote $REMOTE_MODULE
EOF

	install -o root -g root -m 0644 \
		"$tmp/picohsm.module" "$MODULE_FILE"

	echo "=== Move old backup outside module directory ==="

	if [[ -f "$MODULE_FILE.bak" ]]; then
		mv -f "$MODULE_FILE.bak" /etc/pkcs11/picohsm.module.bak
	fi

	echo "=== Enumerate remote PicoHSM as ucm ==="

	if ! sudo -u ucm pkcs11-tool \
		--module "$PROXY_MODULE" \
		-L 2>&1 | tee "$tmp/pkcs11-output"; then
		echo "ERROR: PKCS#11 enumeration command failed."
		false
	fi

	if ! grep -q 'token label.*Pico-HSM' "$tmp/pkcs11-output"; then
		echo "ERROR: Pico-HSM token was not detected through the remote proxy."
		false
	fi

	if ! grep -q 'serial num.*ESPICOHSMTR' "$tmp/pkcs11-output"; then
		echo "ERROR: Expected PicoHSM serial number was not detected."
		false
	fi

	echo "=== Restart UCM ==="

	systemctl restart ucm

	echo "=== PicoHSM remote configuration completed ==="
)
