# Segredos do DeskcommCRM e do Supabase dele, derivados da semente do Umbrel.
# Nada disto fica no repositório: cada Umbrel gera os seus.
_dk() { derive_entropy "${app_entropy_identifier}-${1}"; }
_dk_b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }
_dk_hex_b64() { local s; s="$(printf '%s' "${1}" | head -c 64 | sed 's/../\\x&/g')"; printf "%b" "${s}" | openssl base64 -A; }
_dk_jwt() {
  local header payload
  header="$(printf '%s' '{"alg":"HS256","typ":"JWT"}' | _dk_b64url)"
  payload="$(printf '{"role":"%s","iss":"supabase","iat":1767225600,"exp":2082758400}' "${1}" | _dk_b64url)"
  printf '%s.%s.%s' "${header}" "${payload}" \
    "$(printf '%s.%s' "${header}" "${payload}" | openssl dgst -sha256 -hmac "${APP_EXATO_DESKCOMM_JWT_SECRET}" -binary | _dk_b64url)"
}

export APP_EXATO_DESKCOMM_DB_PASSWORD="$(_dk db-password)"
export APP_EXATO_DESKCOMM_JWT_SECRET="$(_dk jwt-secret)"
export APP_EXATO_DESKCOMM_ANON_KEY="$(_dk_jwt anon)"
export APP_EXATO_DESKCOMM_SERVICE_KEY="$(_dk_jwt service_role)"
export APP_EXATO_DESKCOMM_SECRET_KEY_BASE="$(_dk secret-key-base)$(_dk secret-key-base-2)"
export APP_EXATO_DESKCOMM_REALTIME_ENC_KEY="$(_dk realtime-enc | head -c 16)"
export APP_EXATO_DESKCOMM_PG_META_KEY="$(_dk pg-meta)"
export APP_EXATO_DESKCOMM_DASHBOARD_PASSWORD="$(_dk dashboard)"
export APP_EXATO_DESKCOMM_S3_KEY_ID="$(_dk s3-id | head -c 32)"
export APP_EXATO_DESKCOMM_S3_KEY_SECRET="$(_dk s3-secret)"

export APP_EXATO_DESKCOMM_INTERNAL_SECRET="$(_dk internal)"
export APP_EXATO_DESKCOMM_INTERNAL_CRON_SECRET="$(_dk internal-cron)"
export APP_EXATO_DESKCOMM_NUVEMSHOP_KEY="$(_dk nuvemshop)"
export APP_EXATO_DESKCOMM_CPF_KEY="$(_dk_hex_b64 "$(_dk cpf)")"
export APP_EXATO_DESKCOMM_AI_CRED_KEY="$(_dk_hex_b64 "$(_dk ai-cred)")"
export APP_EXATO_DESKCOMM_WAHA_BYO_KEY="$(_dk_hex_b64 "$(_dk waha-byo)")"
export APP_EXATO_DESKCOMM_IMPERSONATE_SECRET="$(_dk impersonate)"
export APP_EXATO_DESKCOMM_LGPD_KEY="$(_dk lgpd)"
export APP_EXATO_DESKCOMM_WAHA_HMAC="$(_dk waha-hmac)"
export APP_EXATO_DESKCOMM_SRH_TOKEN="$(_dk srh)"
export APP_EXATO_DESKCOMM_WAHA_API_KEY="$(_dk waha-api)"
export APP_EXATO_DESKCOMM_WAHA_API_KEY_SHA512="$(printf '%s' "${APP_EXATO_DESKCOMM_WAHA_API_KEY}" | openssl dgst -sha512 | sed 's/^.* //')"
