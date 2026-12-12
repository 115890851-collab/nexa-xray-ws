FROM alpine:3.20

RUN apk add --no-cache ca-certificates curl unzip nginx \
    && curl -fsSL -o /tmp/xray.zip \
       https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip \
    && unzip -o /tmp/xray.zip -d /usr/local/bin xray \
    && chmod +x /usr/local/bin/xray \
    && rm -f /tmp/xray.zip \
    && curl -fsSL -o /usr/local/bin/cloudflared \
       https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 \
    && chmod +x /usr/local/bin/cloudflared \
    && mkdir -p /run/nginx /var/www/html

COPY index.html /var/www/html/index.html
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# NexaCloud injects $PORT; 8080 is only a local default.
ENV PORT=8080
EXPOSE 8080

CMD ["/entrypoint.sh"]
