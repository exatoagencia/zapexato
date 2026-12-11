# Imagem do Rito para o Umbrel. O código vem de matheusmongarde/rito, baixado pelo
# workflow "Imagem do Rito" para a pasta rito/ antes do build. O projeto original não
# tem Dockerfile: ele foi feito para rodar com systemd + Caddy num servidor Linux.
# A mesma imagem roda a API (rito-entrypoint api) e o site (rito-entrypoint web).

FROM node:24-bookworm-slim AS painel
WORKDIR /app/painel
COPY rito/painel/package.json rito/painel/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY rito/painel/ ./
RUN npm run build

FROM node:24-bookworm-slim AS api
WORKDIR /app/api
COPY rito/api/package.json rito/api/package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund
COPY rito/api/ ./

FROM caddy:2.10.2 AS caddy

FROM node:24-bookworm-slim
WORKDIR /app/api
ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=3000 \
    XDG_DATA_HOME=/tmp/caddy \
    XDG_CONFIG_HOME=/tmp/caddy
COPY --from=caddy /usr/bin/caddy /usr/bin/caddy
COPY --from=api --chown=node:node /app/api /app/api
COPY --from=painel /app/painel/dist /app/painel/dist
COPY rito/landing /app/landing
COPY imagens/rito/Caddyfile /etc/rito/Caddyfile
COPY --chown=node:node imagens/rito/preparar-banco.mjs /app/api/preparar-banco-umbrel.mjs
COPY --chmod=755 imagens/rito/entrypoint.sh /usr/local/bin/rito-entrypoint
# O usuário "node" da imagem já é o 1000:1000, o mesmo dono da pasta de dados do Umbrel.
USER node
EXPOSE 3000 8080
ENTRYPOINT ["rito-entrypoint"]
CMD ["api"]
