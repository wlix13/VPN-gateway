# VPN Gateway

A minimal Docker container that wraps [Xray-core](https://github.com/XTLS/Xray-core) with transparent proxy (`tproxy`) support. The entrypoint configures `iptables` and policy routing so all container egress is intercepted and tunneled through Xray before leaving the host.

## Highlights

- Alpine-based image with Xray binary copied from the official `ghcr.io/xtls/xray-core` image
- Transparent proxy via `iptables TPROXY` — no per-app proxy configuration needed
- Idempotent rule setup: rules are checked before insertion, safe to restart
- RFC 1918 and loopback traffic bypasses the tunnel automatically
- Xray's own traffic (mark `255`) is excluded to prevent routing loops

## Container Images

![Github Container Registry badge](https://img.shields.io/badge/Registry-Github%20Container%20Registry-2496ED?logo=podman&logoColor=white)

```
ghcr.io/wlix13/vpn-gateway:latest
```

## How It Works

1. `entrypoint.sh` adds an `ip rule` routing packets marked `1` through table `100`, which sends them to loopback — allowing `TPROXY` to intercept them.
2. All outbound internet traffic is marked `1` via `iptables MARK`.
3. Marked TCP/UDP packets are redirected to Xray's `dokodemo-door` inbound on port `12345` using `TPROXY`.
4. Xray handles the traffic according to `config.json` and forwards it through the configured outbound.
5. After rules are applied, `exec "$@"` hands off to the container `CMD` (defaults to `xray -config /etc/xray/config.json`).

## Requirements

The container must run with elevated network privileges:

```yaml
privileged: true
# or, more granular:
cap_add:
  - NET_ADMIN
  - NET_RAW
```

## Usage

### Docker Compose

See [`examples/docker-compose.yml`](examples/docker-compose.yml) for a minimal setup.

Mount your Xray client config at `/etc/xray/config.json`:

```yaml
volumes:
  - /path/to/config.json:/etc/xray/config.json:ro
```

### Build Locally

```shell
docker build -f Containerfile -t vpn-gateway .
# or with podman
podman build -f Containerfile -t vpn-gateway .
```

### Run

```shell
docker run --rm --privileged \
  -v /path/to/config.json:/etc/xray/config.json:ro \
  ghcr.io/wlix13/vpn-gateway:latest
```

## Configuration

An annotated example config is provided at [`examples/config.json`](examples/config.json). Key points:

- Inbound `tproxy` on port `12345` receives intercepted traffic (`followRedirect: true`)
- Inbound `proxy` on port `2080` exposes a SOCKS5/HTTP mixed proxy for explicit use
- All Xray outbound connections use `mark: 255` in `sockopt` to bypass the `iptables` rules and avoid loops
- `direct` outbound also carries `mark: 255` for the same reason

## License

MIT
