FROM node:24.1-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

FROM node:24-alpine
# CACHE_DATE changes daily so CI's layer cache cannot keep a stale apk upgrade.
ARG CACHE_DATE=none
# Runtime only needs `node`: drop the bundled package managers (their own deps are a frequent source of CVEs)
# and pick up Alpine security fixes released since the base image was built.
RUN rm -rf /usr/local/lib/node_modules /opt/yarn-* \
      /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack /usr/local/bin/yarn /usr/local/bin/yarnpkg \
    && : "$CACHE_DATE" && apk upgrade --no-cache
ENV NODE_ENV=production
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src
USER 1000:1000
EXPOSE 3000
CMD ["node", "src/server.js"]