#!/bin/sh
# rito-entrypoint api  -> prepara o banco e sobe a API (migrações rodam ao subir)
# rito-entrypoint web  -> sobe o Caddy com o painel, a landing e o /api
set -e

case "${1:-api}" in
  api)
    # Chaves derivadas da semente do app no Umbrel, quando não vierem definidas.
    if [ -n "$RITO_SEMENTE" ]; then
      [ -n "$RITO_CHAVE_SEGREDOS" ] || RITO_CHAVE_SEGREDOS=$(node -e 'process.stdout.write(require("crypto").createHash("sha256").update(process.env.RITO_SEMENTE + ":segredos").digest("base64"))')
      [ -n "$RITO_CHAVE_BACKUP" ] || RITO_CHAVE_BACKUP=$(node -e 'process.stdout.write(require("crypto").createHash("sha256").update(process.env.RITO_SEMENTE + ":backup").digest("base64"))')
      export RITO_CHAVE_SEGREDOS RITO_CHAVE_BACKUP
    fi
    unset RITO_SEMENTE
    mkdir -p "${DOCS_PASTA:-/data/documentos}" "${WA_MIDIA_PASTA:-/data/whatsapp-midias}" "$(dirname "${LEGISLACAO_INDICE:-/data/legislacao/indice.sqlite}")"
    node /app/api/preparar-banco-umbrel.mjs
    exec node server.js
    ;;
  web)
    exec caddy run --config /etc/rito/Caddyfile --adapter caddyfile
    ;;
  *)
    exec "$@"
    ;;
esac
