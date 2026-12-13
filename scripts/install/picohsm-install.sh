#!/usr/bin/env bash
cs_container_header

apt update
apt install -y usbutils pcscd pcsc-tools opensc libccid

cs_container_footer
