#!/usr/bin/env bash

set -euo pipefail

for id in "$@"; do
	for storage in secure storage guest perf; do
		path="/prox/$storage/appdata/$id"
		if [[ -d "$path" ]]; then
			rm -rf -- "$path"
		fi
	done
done
