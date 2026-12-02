#!/usr/bin/env bash
# Sobe o TennisHub para a apresentação: banco, migrations, dados de exemplo, build do app e API.
# Uso: ./demo.sh [--reset] [--skip-build]
set -euo pipefail
cd "$(dirname "$0")/api"

if [ ! -f .env ]; then
  echo "ERRO: crie api/.env a partir de api/.env.example antes (veja o README)." >&2
  exit 1
fi
if [ ! -d node_modules ]; then
  echo "Instalando as dependências da API (só na primeira vez)..."
  npm ci
fi

npm run demo -- "$@"
