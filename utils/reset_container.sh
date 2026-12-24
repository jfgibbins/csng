#!/usr/bin/env bash

for id in "$@"; do
	for storage in secure storage guest perf; do
		path="/prox/$storage/appdata/$id"
		[[ -d "$path" ]] && rm -rf -- "$path"
	done

	deploy -d "$id"
done
