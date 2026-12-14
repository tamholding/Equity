FROM node:22-bookworm-slim AS base
RUN apt-get update && apt-get install -y --no-install-recommends openssl ca-certificates \
  && rm -rf /var/lib/apt/lists/*
WORKDIR /app

FROM base AS deps
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund

FROM deps AS build
COPY . .
# Bounded Node heap keeps the Next.js build within a predictable memory
# envelope on low-RAM hosts. Override with --build-arg NODE_BUILD_OPTIONS=...
ARG NODE_BUILD_OPTIONS="--max-old-space-size=1536"
ENV NEXT_TELEMETRY_DISABLED=1
ENV NODE_OPTIONS=$NODE_BUILD_OPTIONS
RUN npm run build && npm prune --omit=dev --no-audit --no-fund \
  && npm install --no-save --no-audit --no-fund prisma@6.19.3 tsx@4

FROM base AS run
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1
RUN mkdir -p /data/uploads && chown -R node:node /data
COPY --from=build --chown=node:node /app/package.json /app/next.config.ts ./
COPY --from=build --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/.next ./.next
COPY --from=build --chown=node:node /app/public ./public
COPY --from=build --chown=node:node /app/prisma ./prisma
COPY --from=build --chown=node:node /app/src ./src
COPY --from=build --chown=node:node /app/docker/entrypoint.sh ./docker/entrypoint.sh
COPY --from=build --chown=node:node /app/tsconfig.json ./tsconfig.json
USER node
EXPOSE 3480
CMD ["sh", "docker/entrypoint.sh"]
