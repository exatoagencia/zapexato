# Loja particular Exato para umbrelOS

Apps desta loja: **ZapFlow** (exato-zapflow), **SignuDoc** (exato-signudoc), **Rito** (exato-rito), **Pulso** (exato-pulso) e **DeskcommCRM** (exato-deskcomm). A loja só aparece no
Umbrel que adicionar este endereço em App Store → ⋯ → Community App Stores.

## Atualizar a imagem de um app

1. Actions → "Imagem do ZapFlow" ou "Imagem do SignuDoc" → Run workflow.
2. Em Packages → zapflow / signudoc → Package settings, deixe a imagem **Public** (o Umbrel não faz
   login em registro). Só é preciso na primeira vez.
3. Copie a linha `image:` do resumo do workflow para o `docker-compose.yml` do app (no SignuDoc,
   nos serviços `web` e `cron`) e suba a `version` no `umbrel-app.yml`.

## SignuDoc depois de instalar

O SignuDoc não tem Dockerfile próprio (foi feito para a Vercel); a imagem é montada com
`imagens/signudoc/Dockerfile`. Nas configurações do app no Umbrel (variáveis de ambiente do serviço `web`):

- `APP_URL`: endereço **HTTPS** pelo qual o app é aberto, por exemplo o nome Tailscale do Umbrel com a
  porta 4195. Os links enviados aos signatários usam esse endereço.
- E-mail: `SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` e `EMAIL_FROM` (ou `RESEND_API_KEY`).

No primeiro acesso, a página /setup pede um token: é a senha que o Umbrel mostra para o app.
