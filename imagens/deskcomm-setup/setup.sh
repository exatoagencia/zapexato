#!/bin/sh
# Prepara o banco do DeskcommCRM (o que o install.sh do projeto faz na VPS):
# extensões, schema e primeiro admin. Pode rodar de novo sem estragar nada.
set -eu
DB="${SUPABASE_DB_URL:?}"
GW="${SUPABASE_GATEWAY:?}"
KEY="${SUPABASE_SERVICE_ROLE_KEY:?}"
EMAIL="${OWNER_EMAIL:?}"
SENHA="${OWNER_PASSWORD:?}"

echo "[setup] esperando o banco..."
until psql "$DB" -tAc 'select 1' >/dev/null 2>&1; do sleep 3; done

echo "[setup] extensões vector, citext e pg_trgm"
psql "$DB" -v ON_ERROR_STOP=1 -q -c "create extension if not exists vector with schema public; create extension if not exists citext with schema public; create extension if not exists pg_trgm with schema public;"

tem=$(psql "$DB" -tAc "select 1 from information_schema.tables where table_schema='public' and table_name='organizations' limit 1" | tr -d '[:space:]')
if [ "$tem" = "1" ]; then
  echo "[setup] schema já existe: não reaplico"
else
  echo "[setup] aplicando o schema (baseline.sql)..."
  if ! psql "$DB" -v ON_ERROR_STOP=1 -q -f /setup/baseline.sql > /tmp/baseline.log 2>&1; then
    tail -30 /tmp/baseline.log
    echo "[setup] o schema falhou num banco novo" >&2
    exit 1
  fi
fi
echo "[setup] tabelas no schema public: $(psql "$DB" -tAc "select count(*) from information_schema.tables where table_schema='public'" | tr -d '[:space:]')"

echo "[setup] esperando o serviço de login..."
until curl -fsS -o /dev/null "$GW/auth/v1/health" -H "apikey: $KEY"; do sleep 3; done

echo "[setup] criando o primeiro admin ($EMAIL)"
corpo=$(printf '{"email":"%s","password":"%s","email_confirm":true,"user_metadata":{"locale":"pt-BR"}}' "$EMAIL" "$SENHA")
curl -sS -o /dev/null -w "[setup] auth/admin/users: %{http_code}\n" -X POST "$GW/auth/v1/admin/users" \
  -H "apikey: $KEY" -H "Authorization: Bearer $KEY" -H "Content-Type: application/json" -d "$corpo" || true

psql "$DB" -v ON_ERROR_STOP=1 -q -v email="$EMAIL" <<'SQL'
select set_config('deskcomm.owner_email', :'email', false);
do $$
declare v_org uuid; v_uid uuid; v_email text := current_setting('deskcomm.owner_email');
begin
  select id into v_uid from auth.users where email = v_email;
  if v_uid is null then
    raise exception 'usuário % não encontrado no auth.users', v_email;
  end if;
  select id into v_org from public.organizations where slug = 'minha-empresa';
  if v_org is null then
    insert into public.organizations (slug, display_name, legal_name, locale, created_by)
    values ('minha-empresa', 'Minha Empresa', 'Minha Empresa', 'pt-BR', v_uid)
    returning id into v_org;
  end if;
  insert into public.user_organizations (user_id, organization_id, role, accepted_at)
  values (v_uid, v_org, 'admin', now())
  on conflict (user_id, organization_id) do update set role = 'admin', revoked_at = null;
  if not exists (select 1 from public.platform_admins where user_id = v_uid and revoked_at is null) then
    insert into public.platform_admins (user_id, granted_by, scope, mfa_required, reason)
    values (v_uid, v_uid, 'full', false, 'Bootstrap inicial do self-host (Umbrel)');
  end if;
end $$;
SQL
echo "[setup] pronto"
