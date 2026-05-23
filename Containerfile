FROM ghcr.io/xtls/xray-core:latest AS xray

FROM alpine:latest

RUN apk add --no-cache iptables ip6tables iproute2 ca-certificates tzdata

COPY --from=xray /usr/local/bin/xray /usr/bin/xray
COPY --from=xray /usr/local/share/xray /usr/local/share/xray

COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

CMD ["xray", "-config", "/etc/xray/config.json"]
