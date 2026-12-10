#!/usr/bin/env bash
cs_container_header

msg_info "Installing Apt-Cacher Ultra"
setup_deb822_repo \
	"apt-cacher-ultra" \
	"https://linsomniac.github.io/apt-cacher-ultra/apt-cacher-ultra.gpg" \
	"https://linsomniac.github.io/apt-cacher-ultra/" \
	"stable" \
	"main"
apt_update_safe
pkg_install apt-cacher-ultra

cat > /etc/apt-cacher-ultra/config.toml <<- EOF
	[cache]
	dir = "/var/cache/apt-cacher-ultra"
	listen = "0.0.0.0:3142"

	[admin]
	listen = "0.0.0.0:6789"

	[tls_mitm]
	enabled = false

	[adoption]
	enabled = false
EOF
cat > /etc/avahi/services/apt-cacher-ultra.service <<- EOF
	<?xml version="1.0" standalone='no'?>
	<!DOCTYPE service-group SYSTEM "avahi-service.dtd">
	<service-group>
		<name replace-wildcards="yes">apt-cacher-ultra proxy on %h</name>
		<service protocol="ipv4">
			<type>_apt_proxy._tcp</type>
			<port>3142</port>
			<txt-record>Ubuntu and Debian APT repository cache; <!--
				-->http://apt-cacher-ultra.local:6789/;</txt-record>
		</service>
	</service-group>
EOF

systemctl restart -q apt-cacher-ultra avahi-daemon
msg_ok "Installed Apt-Cacher Ultra and Avahi"

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Stats" "http://${LOCAL_IP}:6789"
