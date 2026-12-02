FROM nginxinc/nginx-unprivileged:1.30-alpine
USER root
# The base image pins nginx (and its dynamic modules) to an exact version in /etc/apk/world, so a plain
# `apk upgrade` holds nginx back and leaves its CVEs unpatched. This static frontend uses no dynamic
# modules, so drop them, re-add nginx unpinned, then upgrade everything else.
# CACHE_DATE changes daily so CI's layer cache cannot keep a stale upgrade.
ARG CACHE_DATE=none
RUN : "$CACHE_DATE"     && apk del --no-cache nginx-module-geoip nginx-module-image-filter nginx-module-njs nginx-module-xslt     && apk add --no-cache --upgrade nginx     && apk upgrade --no-cache
ENV BACKEND_URL=http://backend:3000 \
    NGINX_ENVSUBST_FILTER=^BACKEND_
COPY default.conf.template /etc/nginx/templates/default.conf.template
COPY public/ /usr/share/nginx/html/
USER 101
EXPOSE 8080