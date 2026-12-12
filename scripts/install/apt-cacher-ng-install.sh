#!/usr/bin/env bash
cs_container_header

msg_info "Installing Apt-Cacher NG"
pkg_install apt-cacher-ng

cat > /etc/apt-cacher-ng/zzz_override.conf <<- EOF
	# Allow HTTPS proxy tunneling on port 443.
	PassThroughPattern: ^.*:443$
EOF
cat > /etc/avahi/services/apt-cacher-ng.service <<- EOF
	<?xml version="1.0" standalone='no'?>
	<!DOCTYPE service-group SYSTEM "avahi-service.dtd">
	<service-group>
		<name replace-wildcards="yes">apt-cacher-ng proxy on %h</name>
		<service protocol="ipv4">
			<type>_apt_proxy._tcp</type>
			<port>3142</port>
			<txt-record>Debian, Ubuntu APT and Alpine APK HTTP repository cache; <!--
				-->http://10.0.4.4:3142/acng-report.html</txt-record>
		</service>
	</service-group>
EOF

systemctl restart -q apt-cacher-ng avahi-daemon
msg_ok "Installed Apt-Cacher NG"

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Stats" "http://${LOCAL_IP}:3142/acng-report.html"

cs_container_footer
