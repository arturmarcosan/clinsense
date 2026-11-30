#!/usr/bin/env bash
# Derruba tudo, inclusive volumes. Pode rodar varias vezes.
set -euo pipefail
cd "$(dirname "$0")/.."
touch .env mosquitto/passwd
# containers de Lambda criados pelo LocalStack ficam fora do compose
docker ps -aq --filter "network=clinsense_net" --filter "name=lambda" | xargs -r docker rm -f -v
docker compose down -v --remove-orphans
rm -f terraform/terraform.tfstate*
[ -s .env ] || rm -f .env
[ -s mosquitto/passwd ] || rm -f mosquitto/passwd
docker ps
docker volume ls
