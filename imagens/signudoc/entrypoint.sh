#!/bin/sh
# web:  aplica as migrações do banco e sobe o SignuDoc.
# cron: chama uma vez por dia as rotinas internas que, na Vercel, o cron dela chama
#       (limpeza/lembretes e reenvio de webhooks). Veja "Daily cleanup" em docs/self-hosting.md.
set -e

case "${1:-web}" in
  web)
    mkdir -p "${STORAGE_LOCAL_DIR:-/app/data/storage}"
    tries=0
    until node db/migrate.mjs; do
      tries=$((tries + 1))
      if [ "$tries" -ge 30 ]; then
        echo "[signudoc] o banco não respondeu; desistindo" >&2
        exit 1
      fi
      echo "[signudoc] esperando o banco ($tries)..." >&2
      sleep 3
    done
    exec node_modules/.bin/next start -H 0.0.0.0 -p "${PORT:-3000}"
    ;;
  cron)
    target="${SIGNUDOC_INTERNAL_URL:-http://web:3000}"
    sleep 300
    while true; do
      for route in /api/internal/retention /api/internal/webhooks; do
        node -e '
          const [url, secret] = process.argv.slice(1);
          const headers = secret ? { authorization: "Bearer " + secret } : {};
          fetch(url, { method: "POST", headers })
            .then((r) => console.log(new Date().toISOString(), url, r.status))
            .catch((e) => console.error(new Date().toISOString(), url, e.message));
        ' "$target$route" "${RETENTION_JOB_SECRET:-}" || true
      done
      sleep 86400
    done
    ;;
  *)
    exec "$@"
    ;;
esac
