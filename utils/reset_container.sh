#!/usr/bin/env bash

for id in "$@"; do
	for storage in storage guest perf; do
		path="/prox/$storage/appdata/$id"
		[[ -d "$path" ]] && rm -rf -- "$path"
	done
done
