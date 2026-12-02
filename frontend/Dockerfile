FROM nginxinc/nginx-unprivileged:1.30-alpine
# Pick up Alpine security fixes released since the base image was built.
USER root
# CACHE_DATE changes daily so CI's layer cache cannot keep a stale apk upgrade.
ARG CACHE_DATE=none
RUN : "$CACHE_DATE" && apk upgrade --no-cache
ENV BACKEND_URL=http://backend:3000 \
    NGINX_ENVSUBST_FILTER=^BACKEND_
COPY default.conf.template /etc/nginx/templates/default.conf.template
COPY public/ /usr/share/nginx/html/
USER 101
EXPOSE 8080