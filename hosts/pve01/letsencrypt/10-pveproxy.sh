#!/bin/sh
# certbot deploy hook: /etc/letsencrypt/renewal-hooks/deploy/10-pveproxy.sh
# Installs the wildcard cert into pveproxy after each renewal.
set -eu
[ "$RENEWED_LINEAGE" = /etc/letsencrypt/live/lab.syachin.work ] || exit 0
cp "$RENEWED_LINEAGE/fullchain.pem" /etc/pve/local/pveproxy-ssl.pem
cp "$RENEWED_LINEAGE/privkey.pem"   /etc/pve/local/pveproxy-ssl.key
systemctl restart pveproxy
