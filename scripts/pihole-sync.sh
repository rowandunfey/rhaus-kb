#!/bin/sh
# Copy Pi-hole settings from the primary (Pi Zero, .48) to the backup (LXC 111, .49) with nebula-sync.
# One-way: primary -> backup. Run hourly by pihole-sync.timer. Passwords come from /opt/rhaus/secrets.env
# (HOMEPAGE_VAR_PIHOLE_APP_PASSWORD for the primary, HOMEPAGE_VAR_PIHOLE_BACKUP_PASSWORD for the backup)
# and are passed to Docker by name, so they never appear on a command line.
# Selective sync, not FULL_SYNC: a Teleporter import would also copy the primary's web settings and password.
set -eu
IMAGE=ghcr.io/lovelaze/nebula-sync:v0.11.3
set -a; . /opt/rhaus/secrets.env; set +a
PRIMARY="http://192.168.4.48|${HOMEPAGE_VAR_PIHOLE_APP_PASSWORD}"
REPLICAS="http://192.168.4.49|${HOMEPAGE_VAR_PIHOLE_BACKUP_PASSWORD}"
export PRIMARY REPLICAS
exec docker run --rm --name pihole-sync \
  -e PRIMARY -e REPLICAS \
  -e FULL_SYNC=false \
  -e RUN_GRAVITY=true \
  -e TZ=America/New_York \
  -e CLIENT_TIMEOUT_SECONDS=120 \
  -e SYNC_CONFIG_DNS=true \
  -e SYNC_CONFIG_DNS_EXCLUDE=interface \
  -e SYNC_CONFIG_RESOLVER=true \
  -e SYNC_GRAVITY_GROUP=true \
  -e SYNC_GRAVITY_AD_LIST=true \
  -e SYNC_GRAVITY_AD_LIST_BY_GROUP=true \
  -e SYNC_GRAVITY_DOMAIN_LIST=true \
  -e SYNC_GRAVITY_DOMAIN_LIST_BY_GROUP=true \
  -e SYNC_GRAVITY_CLIENT=true \
  -e SYNC_GRAVITY_CLIENT_BY_GROUP=true \
  "$IMAGE"
