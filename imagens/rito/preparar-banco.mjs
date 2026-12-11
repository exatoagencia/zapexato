// Prepara o banco antes da API subir: espera o Postgres e cria o papel sem privilégios
// (rito_app) que a API assume a cada conexão. O resto (tabelas e permissões) a API cria
// sozinha nas migrações. Equivale ao passo 2 do INSTALAR.md.
import pg from 'pg';

const papel = process.env.DB_PAPEL || 'rito_app';
if (!/^[a-z_][a-z0-9_]{0,62}$/.test(papel)) throw new Error('DB_PAPEL inválido.');

let ultimoErro;
for (let tentativa = 1; tentativa <= 60; tentativa++) {
  const cliente = new pg.Client({ connectionString: process.env.DATABASE_URL });
  try {
    await cliente.connect();
    await cliente.query(`DO $$ BEGIN
      IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '${papel}') THEN CREATE ROLE ${papel} NOLOGIN; END IF;
    END $$`);
    await cliente.query(`GRANT ${papel} TO CURRENT_USER`).catch(() => {});
    await cliente.end();
    console.log(`[umbrel] banco pronto, papel ${papel} conferido.`);
    process.exit(0);
  } catch (e) {
    ultimoErro = e;
    await cliente.end().catch(() => {});
    await new Promise((r) => setTimeout(r, 2000));
  }
}
console.error('[umbrel] o banco não respondeu:', ultimoErro?.message);
process.exit(1);
