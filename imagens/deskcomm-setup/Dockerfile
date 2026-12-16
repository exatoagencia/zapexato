# Passo de instalação do DeskcommCRM no Umbrel: aplica o schema (baseline.sql da
# mesma versão das imagens do app) no Supabase local e cria o primeiro admin.
# O workflow "Imagem do DeskcommCRM (setup)" baixa o baseline.sql para deskcomm/.
FROM postgres:17-alpine
RUN apk add --no-cache curl
COPY deskcomm/baseline.sql /setup/baseline.sql
COPY --chmod=755 imagens/deskcomm-setup/setup.sh /setup/setup.sh
ENTRYPOINT ["/setup/setup.sh"]
