#!/usr/bin/env bash
if command -v apt-get > /dev/null 2>&1; then
	mkdir -p /etc/apt/apt.conf.d

	for proxy in $(shuf -e 10.0.4.4 10.0.4.5); do
		if timeout 2 bash -c "exec 3<>/dev/tcp/${proxy}/3142" 2> /dev/null; then
			printf 'Acquire::http::Proxy "http://%s:3142/";\n' "$proxy" \
				> /etc/apt/apt.conf.d/99proxy
			break
		fi
	done
fi

cs_container_header

if command -v node > /dev/null 2>&1; then
	NODE_VERSION="$(node -p 'process.versions.node.split(".")[0]')" setup_nodejs
fi

if command -v go > /dev/null 2>&1; then
	GO_VERSION="$(go version | awk '{print $3}' | sed 's/^go//; s/\.[0-9]*$//')" setup_go
fi

if [[ -x /usr/local/bin/uv ]]; then
	setup_uv
fi

dotnet_version="$(
	dpkg-query -W -f='${db:Status-Abbrev} ${binary:Package}\n' \
		'dotnet-sdk-*' 2> /dev/null |
		awk '
		$1 ~ /^ii/ {
			sub(/^dotnet-sdk-/, "", $2)
			sub(/\..*$/, "", $2)
			print $2
			exit
		}
	' || true
)"

if [[ -n "$dotnet_version" ]]; then
	DOTNET_VERSION="$dotnet_version" DOTNET_TYPE=sdk setup_dotnet || return $?
fi

cs_container_footer
msg_ok "Update image complete."
