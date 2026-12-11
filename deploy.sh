#!/usr/bin/env bash
# Деплой nginx-шлюза. Запускается из GitHub Actions или руками:
#   IMAGE=ghcr.io/<owner>/<repo>:latest ./deploy.sh
set -euo pipefail

: "${IMAGE:?нужна переменная IMAGE (например ghcr.io/owner/repo:latest)}"
DEPLOY_PATH="${DEPLOY_PATH:-/opt/landing}"
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"

mkdir -p "$DEPLOY_PATH"
[ "$SRC_DIR" = "$(cd "$DEPLOY_PATH" && pwd)" ] || cp "$SRC_DIR/docker-compose.yml" "$DEPLOY_PATH/"
cd "$DEPLOY_PATH"

touch .env
sed -i '/^IMAGE=/d' .env
echo "IMAGE=$IMAGE" >> .env

if [ -n "${GHCR_TOKEN:-}" ]; then
  echo "$GHCR_TOKEN" | docker login ghcr.io -u "${GHCR_USER:-github}" --password-stdin
fi

docker network inspect web >/dev/null 2>&1 || docker network create web
docker compose pull gateway
[ -n "${GHCR_TOKEN:-}" ] && docker logout ghcr.io >/dev/null || true
docker compose up -d --no-build --remove-orphans
docker image prune -f >/dev/null

sleep 2
docker compose exec -T gateway nginx -t
docker compose ps
echo ">> Готово"
