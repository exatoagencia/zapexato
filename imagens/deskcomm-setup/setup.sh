#!/bin/sh
# Prepara o banco do DeskcommCRM (o que o install.sh/update.sh do projeto fazem
# na VPS): extensões, schema (baseline.sql) e primeiro admin.
# - O schema só conta como aplicado quando o arquivo vai até o fim: a marca
#   fica em umbrel_setup.baseline com a versão. Sem ela, reaplica (o baseline
#   é feito para ser reaplicado: é o que o update.sh do projeto faz).
# - Nenhuma espera é infinita: sem banco ou login em 10 min, sai com erro.
set -eu
DB="${SUPABASE_DB_URL:?}"
GW="${SUPABASE_GATEWAY:?}"
KEY="${SUPABASE_SERVICE_ROLE_KEY:?}"
EMAIL="${OWNER_EMAIL:?}"
SENHA="${OWNER_PASSWORD:?}"
VERSAO="${BASELINE_VERSAO:-v1.152.0}"
BENIGNOS='already exists|multiple primary keys|multiple default values|is already a member|already a partition'

esperar() { # esperar <descrição> <comando...>
  desc="$1"; shift; n=0
  until "$@" >/dev/null 2>&1; do
    n=$((n + 1))
    if [ "$n" -ge 200 ]; then echo "[setup] desisti de esperar: $desc" >&2; exit 1; fi
    sleep 3
  done
}

echo "[setup] esperando o banco..."
esperar "banco" psql "$DB" -tAc 'select 1'

echo "[setup] extensões vector, citext e pg_trgm"
psql "$DB" -v ON_ERROR_STOP=1 -q -c "create extension if not exists vector with schema public; create extension if not exists citext with schema public; create extension if not exists pg_trgm with schema public;"
psql "$DB" -v ON_ERROR_STOP=1 -q -c "create schema if not exists umbrel_setup; create table if not exists umbrel_setup.baseline (versao text primary key, aplicado_em timestamptz not null default now());"

feito=$(psql "$DB" -tAc "select 1 from umbrel_setup.baseline where versao = '$VERSAO'" | tr -d '[:space:]')
if [ "$feito" = "1" ]; then
  echo "[setup] schema $VERSAO já aplicado"
else
  passada=1
  while :; do
    echo "[setup] aplicando o schema $VERSAO (passada $passada de 3)..."
    rc=0
    psql "$DB" -q -f /setup/baseline.sql > /tmp/baseline.log 2>&1 || rc=$?
    erros=$(grep -iE 'ERROR|FATAL' /tmp/baseline.log | grep -viE "$BENIGNOS" || true)
    if [ "$rc" -eq 0 ] && [ -z "$erros" ]; then break; fi
    echo "[setup] o schema não fechou (psql saiu com $rc). Primeiros erros:"
    { [ -n "$erros" ] && printf '%s\n' "$erros" || tail -5 /tmp/baseline.log; } | head -20
    if [ "$passada" -ge 3 ]; then echo "[setup] desisti depois de 3 passadas" >&2; exit 1; fi
    passada=$((passada + 1)); sleep 10
  done
  psql "$DB" -v ON_ERROR_STOP=1 -q -c "insert into umbrel_setup.baseline (versao) values ('$VERSAO') on conflict do nothing; notify pgrst, 'reload schema';"
  echo "[setup] schema $VERSAO aplicado"
fi
echo "[setup] tabelas no schema public: $(psql "$DB" -tAc "select count(*) from information_schema.tables where table_schema='public'" | tr -d '[:space:]')"

echo "[setup] esperando o serviço de login..."
esperar "login" curl -fsS -o /dev/null "$GW/auth/v1/health" -H "apikey: $KEY"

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
