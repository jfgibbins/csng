#!/usr/bin/env bash
cs_container_header

msg_info "Installing Squid"
$STD apt install -y squid squid-openssl nginx openssl ca-certificates openssh-client sshpass curl gnupg
update-alternatives --set squid /usr/sbin/squid-openssl || {
	msg_error "Could not select Squid's OpenSSL build, required for SSL bump."
	exit 1
}
msg_ok "Installed Squid"

msg_info "Installing GoAccess"
. /etc/os-release
install -d -m 0755 /usr/share/keyrings
curl -fsSL https://deb.goaccess.io/gnugpg.key |
	gpg --dearmor --yes -o /usr/share/keyrings/goaccess.gpg
cat > /etc/apt/sources.list.d/goaccess.sources <<- EOF
	Types: deb
	URIs: https://deb.goaccess.io/
	Suites: ${VERSION_CODENAME}
	Components: main
	Architectures: $(dpkg --print-architecture)
	Signed-By: /usr/share/keyrings/goaccess.gpg
EOF
$STD apt update
$STD apt install -y goaccess
msg_ok "Installed GoAccess"

configure_squid_ssl_bump() (
	local squid_ssl_dir="/etc/squid/ssl_cert"
	local squid_key="${squid_ssl_dir}/squid-bump.key"
	local ssl_db="/var/lib/ssl_db"
	local certgen="/usr/lib/squid/security_file_certgen"
	local remote ca_request ca_certificate temp_dir ca_passphrase_b64 key_tmp key_pub cert_pub
	local name
	set -o pipefail

	for name in CA_ROOT_IP CA_ROOT_USER CA_ROOT_DIR CA_ROOT_PASSPHRASE CSNG_ADMIN_PASSWORD; do
		if [[ -z "${!name:-}" ]]; then
			msg_error "Required CA access setting is missing: ${name}"
			return 1
		fi
	done
	remote="${CA_ROOT_USER}@${CA_ROOT_IP}"
	ca_request="${CA_ROOT_DIR}/requests/squid-intermediate.csr"
	ca_certificate="${CA_ROOT_DIR}/certs/squid-intermediate.crt"

	[[ -x "$certgen" ]] || {
		msg_error "Squid certificate helper is missing: ${certgen}"
		return 1
	}

	temp_dir="$(mktemp -d)" || return 1
	trap 'rm -rf -- "$temp_dir"' EXIT

	install -d -o root -g proxy -m 0750 "$squid_ssl_dir" || return 1
	if [[ ! -s "$squid_key" ]]; then
		key_tmp="${temp_dir}/squid-bump.key"
		openssl genrsa -out "$key_tmp" 3072 || return 1
		install -o root -g proxy -m 0640 "$key_tmp" "$squid_key" || return 1
	fi

	openssl req -new -key "$squid_key" \
		-subj "/CN=CSNG Squid TLS Inspection Intermediate" \
		-out "${temp_dir}/squid-intermediate.csr" || return 1

	SSHPASS="${CSNG_ADMIN_PASSWORD}" sshpass -e ssh \
		-o BatchMode=no \
		-o StrictHostKeyChecking=accept-new \
		-o PreferredAuthentications=password \
		-o PubkeyAuthentication=no \
		"$remote" \
		"install -d -m 0700 -- $(printf '%q' "${CA_ROOT_DIR}/requests") $(printf '%q' "${CA_ROOT_DIR}/certs")" || {
		msg_error "Could not prepare the Squid certificate request on the CA host."
		return 1
	}

	SSHPASS="${CSNG_ADMIN_PASSWORD}" sshpass -e scp \
		-o BatchMode=no \
		-o StrictHostKeyChecking=accept-new \
		-o PreferredAuthentications=password \
		-o PubkeyAuthentication=no \
		"${temp_dir}/squid-intermediate.csr" \
		"${remote}:${ca_request}" || {
		msg_error "Could not copy the Squid certificate request to the CA host."
		return 1
	}

	ca_passphrase_b64="$(printf '%s' "$CA_ROOT_PASSPHRASE" | base64 -w 0)"
	{
		printf 'CA_ROOT_DIR=%q\nCA_ROOT_REQUEST=%q\nCA_ROOT_CERT=%q\n' \
			"$CA_ROOT_DIR" "$ca_request" "$ca_certificate"
		printf 'CA_ROOT_PASSPHRASE_B64=%q\n' "$ca_passphrase_b64"
		cat <<- 'REMOTE'
			set -euo pipefail
			CA_ROOT_PASSPHRASE="$(printf '%s' "$CA_ROOT_PASSPHRASE_B64" | base64 -d)"
			export CA_ROOT_PASSPHRASE
			unset CA_ROOT_PASSPHRASE_B64

			openssl req -in "$CA_ROOT_REQUEST" -verify -noout
			csr_pub="$(openssl req -in "$CA_ROOT_REQUEST" -pubkey -noout |
				openssl pkey -pubin -outform DER | sha256sum | awk '{print $1}')"
			cert_pub=""
			if [[ -s "$CA_ROOT_CERT" ]]; then
				cert_pub="$(openssl x509 -in "$CA_ROOT_CERT" -pubkey -noout |
					openssl pkey -pubin -outform DER | sha256sum | awk '{print $1}')"
			fi

			if [[ "$csr_pub" != "$cert_pub" ]]; then
				cert_tmp="$(mktemp "${CA_ROOT_CERT}.XXXXXX")"
				trap 'rm -f -- "$cert_tmp"' EXIT
				openssl ca \
					-config "${CA_ROOT_DIR}/ca-issuance.cnf" \
					-extensions intermediate_ca \
					-in "$CA_ROOT_REQUEST" \
					-out "$cert_tmp" \
					-notext -batch \
					-passin env:CA_ROOT_PASSPHRASE
				openssl verify -CAfile "${CA_ROOT_DIR}/root-ca.crt" "$cert_tmp"
				mv -f -- "$cert_tmp" "$CA_ROOT_CERT"
				trap - EXIT
			fi

			openssl verify -CAfile "${CA_ROOT_DIR}/root-ca.crt" "$CA_ROOT_CERT"
		REMOTE
	} | SSHPASS="${CSNG_ADMIN_PASSWORD}" sshpass -e ssh \
		-o BatchMode=no \
		-o StrictHostKeyChecking=accept-new \
		-o PreferredAuthentications=password \
		-o PubkeyAuthentication=no \
		"$remote" \
		"bash -s" || {
		msg_error "The CA host could not sign the Squid intermediate certificate."
		return 1
	}

	SSHPASS="${CSNG_ADMIN_PASSWORD}" sshpass -e scp \
		-o BatchMode=no \
		-o StrictHostKeyChecking=accept-new \
		-o PreferredAuthentications=password \
		-o PubkeyAuthentication=no \
		"${remote}:${ca_certificate}" "${temp_dir}/squid-intermediate.crt" || {
		msg_error "Could not retrieve the Squid intermediate certificate."
		return 1
	}
	SSHPASS="${CSNG_ADMIN_PASSWORD}" sshpass -e scp \
		-o BatchMode=no \
		-o StrictHostKeyChecking=accept-new \
		-o PreferredAuthentications=password \
		-o PubkeyAuthentication=no \
		"${remote}:${CA_ROOT_DIR}/root-ca.crt" "${temp_dir}/root-ca.crt" || {
		msg_error "Could not retrieve the public root CA certificate."
		return 1
	}

	openssl verify -CAfile "${temp_dir}/root-ca.crt" "${temp_dir}/squid-intermediate.crt" > /dev/null || {
		msg_error "Squid intermediate certificate does not verify against the root CA."
		return 1
	}
	key_pub="$(openssl pkey -in "$squid_key" -pubout -outform DER |
		sha256sum | awk '{print $1}')" || return 1
	cert_pub="$(openssl x509 -in "${temp_dir}/squid-intermediate.crt" -pubkey -noout |
		openssl pkey -pubin -outform DER | sha256sum | awk '{print $1}')" || return 1
	if [[ "$key_pub" != "$cert_pub" ]]; then
		msg_error "Squid intermediate certificate does not match its private key."
		return 1
	fi

	cat "${temp_dir}/squid-intermediate.crt" "${temp_dir}/root-ca.crt" \
		> "${temp_dir}/squid-bump-chain.pem" || return 1
	install -o root -g proxy -m 0644 \
		"${temp_dir}/squid-bump-chain.pem" "${squid_ssl_dir}/squid-bump-chain.pem" || return 1
	install -o root -g root -m 0644 \
		"${temp_dir}/root-ca.crt" "${squid_ssl_dir}/root-ca.crt" || return 1

	if [[ ! -d "${ssl_db}/certs" ]]; then
		"$certgen" -c -s "$ssl_db" -M 16MB || {
			msg_error "Could not initialize Squid's generated certificate database."
			return 1
		}
	fi
	chown -R proxy:proxy "$ssl_db" || return 1
)

msg_info "Configuring Squid TLS inspection"
configure_squid_ssl_bump || exit $?
msg_ok "Prepared a Squid signing intermediate without copying the root private key"

configure_stats_certificate() (
	local ssl_dir="/etc/nginx/ssl"
	local stats_key="${ssl_dir}/squid-stats.key"
	local stats_cert="${ssl_dir}/squid-stats.crt"
	local remote ca_request ca_certificate temp_dir ca_passphrase_b64
	local name

	for name in CA_ROOT_IP CA_ROOT_USER CA_ROOT_DIR CA_ROOT_PASSPHRASE CSNG_ADMIN_PASSWORD LOCAL_IP; do
		if [[ -z "${!name:-}" ]]; then
			msg_error "Required dashboard certificate setting is missing: ${name}"
			return 1
		fi
	done
	[[ "$LOCAL_IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || {
		msg_error "Dashboard certificate requires a valid IPv4 LOCAL_IP: ${LOCAL_IP}"
		return 1
	}

	remote="${CA_ROOT_USER}@${CA_ROOT_IP}"
	ca_request="${CA_ROOT_DIR}/requests/squid-stats.csr"
	ca_certificate="${CA_ROOT_DIR}/certs/squid-stats.crt"
	temp_dir="$(mktemp -d)" || return 1
	trap 'rm -rf -- "$temp_dir"' EXIT

	install -d -m 0755 "$ssl_dir" || return 1
	if [[ ! -s "$stats_key" ]]; then
		openssl genrsa -out "${temp_dir}/squid-stats.key" 3072 || return 1
		install -o root -g root -m 0600 "${temp_dir}/squid-stats.key" "$stats_key" || return 1
	fi

	openssl req -new -key "$stats_key" \
		-subj "/CN=squid.gw" \
		-out "${temp_dir}/squid-stats.csr" || return 1

	SSHPASS="${CSNG_ADMIN_PASSWORD}" sshpass -e ssh \
		-o BatchMode=no \
		-o StrictHostKeyChecking=accept-new \
		-o PreferredAuthentications=password \
		-o PubkeyAuthentication=no \
		"$remote" \
		"install -d -m 0700 -- $(printf '%q' "${CA_ROOT_DIR}/requests") $(printf '%q' "${CA_ROOT_DIR}/certs")" || {
		msg_error "Could not prepare the dashboard certificate request on the CA host."
		return 1
	}

	SSHPASS="${CSNG_ADMIN_PASSWORD}" sshpass -e scp \
		-o BatchMode=no \
		-o StrictHostKeyChecking=accept-new \
		-o PreferredAuthentications=password \
		-o PubkeyAuthentication=no \
		"${temp_dir}/squid-stats.csr" \
		"${remote}:${ca_request}" || {
		msg_error "Could not copy the dashboard certificate request to the CA host."
		return 1
	}

	ca_passphrase_b64="$(printf '%s' "$CA_ROOT_PASSPHRASE" | base64 -w 0)"
	{
		printf 'CA_ROOT_DIR=%q\nCA_ROOT_REQUEST=%q\nCA_ROOT_CERT=%q\n' \
			"$CA_ROOT_DIR" "$ca_request" "$ca_certificate"
		printf 'CA_ROOT_PASSPHRASE_B64=%q\nCA_STATS_IP=%q\n' \
			"$ca_passphrase_b64" "$LOCAL_IP"
		cat <<- 'REMOTE'
			set -euo pipefail
			CA_ROOT_PASSPHRASE="$(printf '%s' "$CA_ROOT_PASSPHRASE_B64" | base64 -d)"
			export CA_ROOT_PASSPHRASE
			unset CA_ROOT_PASSPHRASE_B64

			openssl req -in "$CA_ROOT_REQUEST" -verify -noout
			ext_file="$(mktemp)"
			cert_tmp="$(mktemp "${CA_ROOT_CERT}.XXXXXX")"
			trap 'rm -f -- "$ext_file" "$cert_tmp"' EXIT
			cat > "$ext_file" <<EOF
			[server_cert]
			basicConstraints = critical,CA:FALSE
			keyUsage = critical,digitalSignature,keyEncipherment
			extendedKeyUsage = serverAuth
			subjectAltName = DNS:squid.gw,IP:$CA_STATS_IP
			subjectKeyIdentifier = hash
			authorityKeyIdentifier = keyid,issuer
			EOF

			openssl ca \
				-config "${CA_ROOT_DIR}/ca-issuance.cnf" \
				-extfile "$ext_file" \
				-extensions server_cert \
				-in "$CA_ROOT_REQUEST" \
				-out "$cert_tmp" \
				-notext -batch \
				-passin env:CA_ROOT_PASSPHRASE

			openssl verify -CAfile "${CA_ROOT_DIR}/root-ca.crt" "$cert_tmp"
			openssl x509 -in "$cert_tmp" -noout -checkhost squid.gw
			openssl x509 -in "$cert_tmp" -noout -checkip "$CA_STATS_IP"
			mv -f -- "$cert_tmp" "$CA_ROOT_CERT"
			trap - EXIT
		REMOTE
	} | SSHPASS="${CSNG_ADMIN_PASSWORD}" sshpass -e ssh \
		-o BatchMode=no \
		-o StrictHostKeyChecking=accept-new \
		-o PreferredAuthentications=password \
		-o PubkeyAuthentication=no \
		"$remote" \
		"bash -s" || {
		msg_error "The CA host could not sign the dashboard server certificate."
		return 1
	}

	SSHPASS="${CSNG_ADMIN_PASSWORD}" sshpass -e scp \
		-o BatchMode=no \
		-o StrictHostKeyChecking=accept-new \
		-o PreferredAuthentications=password \
		-o PubkeyAuthentication=no \
		"${remote}:${ca_certificate}" "${temp_dir}/squid-stats.crt" || {
		msg_error "Could not retrieve the dashboard server certificate."
		return 1
	}

	openssl verify -CAfile /etc/squid/ssl_cert/root-ca.crt "${temp_dir}/squid-stats.crt" > /dev/null || {
		msg_error "Dashboard server certificate does not verify against the root CA."
		return 1
	}
	key_pub="$(openssl pkey -in "$stats_key" -pubout -outform DER | sha256sum | awk '{print $1}')" || return 1
	cert_pub="$(openssl x509 -in "${temp_dir}/squid-stats.crt" -pubkey -noout | openssl pkey -pubin -outform DER | sha256sum | awk '{print $1}')" || return 1
	if [[ "$key_pub" != "$cert_pub" ]]; then
		msg_error "Dashboard server certificate does not match its private key."
		return 1
	fi
	openssl x509 -in "${temp_dir}/squid-stats.crt" -noout -checkhost squid.gw > /dev/null || return 1
	openssl x509 -in "${temp_dir}/squid-stats.crt" -noout -checkip "$LOCAL_IP" > /dev/null || return 1
	install -o root -g root -m 0644 "${temp_dir}/squid-stats.crt" "$stats_cert" || return 1
)

configure_stats_certificate || exit $?
msg_ok "Issued the Squid dashboard HTTPS certificate from Greywolfe CA"

msg_info "Configuring Squid"
cat > /etc/squid/squid.conf <<- EOF
	acl localnet src 10.0.0.0/8
	acl localdst dst 10.0.0.0/8
	acl squid_dashboard dst ${LOCAL_IP}
	acl manager proto cache_object

	http_access allow manager localhost
	http_access allow manager localnet
	http_access deny manager
	http_access allow localnet
	http_access deny all

	http_port 3128 ssl-bump \
		cert=/etc/squid/ssl_cert/squid-bump-chain.pem \
		key=/etc/squid/ssl_cert/squid-bump.key \
		generate-host-certificates=on \
		dynamic_cert_mem_cache_size=16MB
	sslcrtd_program /usr/lib/squid/security_file_certgen -s /var/lib/ssl_db -M 16MB
	sslcrtd_children 8 startup=1 idle=1
	acl bump_step1 at_step SslBump1
	ssl_bump splice squid_dashboard
	ssl_bump peek bump_step1
	ssl_bump bump all
	sslproxy_cert_error allow localdst
	sslproxy_cert_sign signTrusted localdst
	coredump_dir /var/spool/squid

	refresh_pattern ^ftp:        1440    20%    10080
	refresh_pattern ^gopher:     1440    0%     1440
	refresh_pattern -i (/cgi-bin/|\\?) 0  0%     0
	refresh_pattern .            0       20%    4320

	httpd_suppress_version_string on
	visible_hostname $(hostname)
	forwarded_for delete
	request_header_access X-Forwarded-For deny all
EOF

$STD squid -k parse
systemctl enable -q --now squid
systemctl restart -q squid
msg_ok "Configured Squid"

msg_info "Configuring GoAccess Dashboard"
mkdir -p /var/www/html/squid
install -m 0644 /etc/squid/ssl_cert/root-ca.crt /var/www/html/squid/csng-root-ca.crt
cat > /var/www/html/squid/proxy.pac <<- 'PAC'
	function FindProxyForURL(url, host) {
	    return "PROXY 10.0.4.3:3128; DIRECT";
	}
PAC
chmod 0644 /var/www/html/squid/proxy.pac
cat > /etc/systemd/system/goaccess.service <<- EOF
	[Unit]
	Description=GoAccess Squid Dashboard
	After=network.target squid.service

	[Service]
	Type=simple
	ExecStart=/usr/bin/goaccess /var/log/squid/access.log --log-format='%%x.%%^ %%~%%L %%h %%^/%%s %%b %%m %%U' --datetime-format='%%s' --real-time-html --addr=127.0.0.1 --port=7890 --ws-url=wss://${LOCAL_IP}:443/ws -o /var/www/html/squid/index.html
	Restart=always
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

cat > /etc/nginx/sites-available/squid-stats <<- EOF
	server {
		listen 80;
		listen 443 ssl;
		server_name squid.gw ${LOCAL_IP} _;
		root /var/www/html/squid;
		index index.html;

		ssl_certificate /etc/nginx/ssl/squid-stats.crt;
		ssl_certificate_key /etc/nginx/ssl/squid-stats.key;

		location = /proxy.pac {
			default_type application/x-ns-proxy-autoconfig;
			allow 10.0.0.0/8;
			deny all;
		}
		location / {
			allow 10.0.0.0/8;
			deny all;
			try_files \$uri \$uri/ =404;
		}
		location /ws {
			allow 10.0.0.0/8;
			deny all;

			proxy_pass http://127.0.0.1:7890;
			proxy_http_version 1.1;
			proxy_set_header Upgrade \$http_upgrade;
			proxy_set_header Connection "upgrade";
			proxy_set_header Host \$host;
			proxy_read_timeout 86400;
		}
	}
EOF

rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/squid-stats /etc/nginx/sites-enabled/squid-stats

$STD nginx -t
$STD systemctl daemon-reload
systemctl enable -q nginx
systemctl restart nginx
systemctl enable -q --now goaccess
msg_ok "Configured GoAccess Dashboard"

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_custom "⚙️" "${BL}" "Proxy: http://${LOCAL_IP}:3128"
msg_url "📊" "Statistics Dashboard (HTTP)" "http://${LOCAL_IP}/"
msg_url "📊" "Statistics Dashboard (HTTPS)" "https://${LOCAL_IP}/"
msg_url "🔐" "Root CA certificate for managed clients" "http://${LOCAL_IP}/csng-root-ca.crt"

cs_container_footer
