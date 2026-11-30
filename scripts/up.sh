#!/usr/bin/env bash
# Sobe o ambiente. Pode rodar varias vezes (idempotente).
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -s .env ]; then
  umask 077
  cat > .env <<ENV
MQTT_USER=clinsense
MQTT_PASSWORD=$(openssl rand -hex 16)
MINIO_ROOT_USER=root$(openssl rand -hex 4)
MINIO_ROOT_PASSWORD=$(openssl rand -hex 24)
MINIO_APP_USER=clinsense-app
MINIO_APP_PASSWORD=$(openssl rand -hex 24)
ENV
fi
set -a; . ./.env; set +a

if [ ! -s mosquitto/passwd ]; then
  docker run --rm eclipse-mosquitto:2 sh -c \
    "mosquitto_passwd -b -c /tmp/p '$MQTT_USER' '$MQTT_PASSWORD' >/dev/null && cat /tmp/p" > mosquitto/passwd
  chmod 644 mosquitto/passwd   # so contem o hash
fi

docker compose up -d --wait

docker compose exec -T minio sh -c "
  mc alias set local http://127.0.0.1:9000 '$MINIO_ROOT_USER' '$MINIO_ROOT_PASSWORD' >/dev/null &&
  mc mb --ignore-existing local/clinsense-raw &&
  (mc admin user add local '$MINIO_APP_USER' '$MINIO_APP_PASSWORD') &&
  (mc admin policy create local clinsense-app /policy.json) &&
  (mc admin policy attach local clinsense-app --user '$MINIO_APP_USER' || true)
"
docker compose ps
