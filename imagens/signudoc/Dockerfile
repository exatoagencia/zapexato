# Imagem do SignuDoc para o Umbrel. O código vem de NYLLON-SOFTWARE/SignuDoc,
# baixado pelo workflow "Imagem do SignuDoc" para a pasta signudoc/ antes do build.
# O projeto original não tem Dockerfile: ele foi feito para a Vercel.

FROM node:24-bookworm-slim AS build
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
COPY signudoc/package.json signudoc/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY signudoc/ ./
RUN npm run build

FROM node:24-bookworm-slim
WORKDIR /app
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    PORT=3000 \
    STORAGE_DRIVER=local \
    STORAGE_LOCAL_DIR=/app/data/storage
# O usuário "node" da imagem já é o 1000:1000, o mesmo dono da pasta de dados do Umbrel.
COPY --from=build --chown=node:node /app /app
COPY --chmod=755 imagens/signudoc/entrypoint.sh /usr/local/bin/signudoc-entrypoint
USER node
EXPOSE 3000
ENTRYPOINT ["signudoc-entrypoint"]
CMD ["web"]
