FROM alpine:3.20

# cloudflared is NOT baked in: it adds ~39MB to the image and the
# platform uploads the whole image on every deploy. entrypoint.sh
# downloads it at startup only when TUNNEL_TOKEN is set.
# The platform runs the container as a non-root user. Alpine's nginx
# is compiled with worker user "nginx" (uid 100), so at startup it
# tries to chown its temp dirs to uid 100 and dies with
# "chown(...) failed (1: Operation not permitted)". Removing the
# nginx account makes the worker run as the container's own user,
# which is what we want here. Verified locally with the Alpine
# nginx binary running as nobody.
RUN apk add --no-cache ca-certificates curl unzip nginx \
    && sed -i '/^nginx:/d' /etc/passwd /etc/group \
    && curl -fsSL -o /tmp/xray.zip \
       https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip \
    && unzip -o /tmp/xray.zip -d /usr/local/bin xray \
    && chmod +x /usr/local/bin/xray \
    && rm -f /tmp/xray.zip \
    && mkdir -p /run/nginx /var/www/html

COPY index.html /var/www/html/index.html
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# NexaCloud injects $PORT; 8080 is only a local default.
ENV PORT=8080
EXPOSE 8080

CMD ["/entrypoint.sh"]
