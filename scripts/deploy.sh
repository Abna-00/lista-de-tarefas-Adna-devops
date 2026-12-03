#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

echo "Iniciando deploy da API..."

export APP_IMAGE="${1:-todo-devops:1.0}"

docker compose config --quiet

if [ "$#" -gt 0 ]; then
    docker compose pull api
    docker compose up -d --no-build --wait
else
    docker compose up -d --build --wait
fi

echo "Validando disponibilidade da API..."

curl --fail --silent --show-error \
    --max-time 10 \
    http://localhost:5000/health

echo

docker compose ps

echo "Deploy realizado com sucesso!"
