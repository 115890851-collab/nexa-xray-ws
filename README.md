# NexaCloud Xray-XHTTP

[中文保姆级教程](README.zh-CN.md)

VLESS over XHTTP (packet-up) behind NexaCloud's HTTPS domain. The container
listens on `$PORT` (injected by NexaCloud); TLS is terminated by the
platform, so no certificate is needed inside the container.

- `Dockerfile` — Alpine + nginx + Xray-core (latest release at build time)
- `entrypoint.sh` — generates the Xray and nginx configs from env vars
- `index.html` — plain page served on every path except the WS path

## Required environment variables

Set these in NexaCloud > your project > Environment Variables.
**Never commit real values to the repo.**

| Name      | Value                                             |
|-----------|---------------------------------------------------|
| `UUID`    | a UUID you generate yourself                      |
| `WS_PATH` | a random path, e.g. `/a1b2c3d4e5f6`               |

The container refuses to start without `UUID`.

## Deploy

1. Push this folder to a GitHub repo (private is fine on the free plan).
2. In NexaCloud: Projects > + Create New > Import the repo.
3. Type: **Server app**. Build settings: leave auto-detected (Dockerfile).
4. Add the two environment variables above, then Deploy.
5. Open `https://<project>.nexaclouds.online/` — you should see the
   plain "notes" page. That means the container is up.

## Client

VLESS, address `<project>.nexaclouds.online`, port `443`, your UUID,
encryption `none`, transport `xhttp`, mode `packet-up`,
path = your `WS_PATH`, TLS on, SNI / Host = `<project>.nexaclouds.online`.

Share link template:

```
vless://<UUID>@<project>.nexaclouds.online:443?encryption=none&security=tls&type=xhttp&mode=packet-up&host=<project>.nexaclouds.online&path=<URL-encoded WS_PATH>#nexa
```

## Optional: Cloudflare Tunnel

Not required — the NexaCloud HTTPS domain already reaches the
container. A tunnel only adds a second hostname on your own domain;
it does not provide raw TCP/UDP ports.

To enable: create a named tunnel in Cloudflare Zero Trust, add a
public hostname pointing at `http://127.0.0.1:18080`, then set the
tunnel token as the `TUNNEL_TOKEN` environment variable in
NexaCloud. Clients then use that hostname instead of the
`nexaclouds.online` one, everything else unchanged. Quick tunnels
(`trycloudflare.com`) are not supported: the hostname changes on
every restart.

## Limits to keep in mind

- XHTTP only: no REALITY, no raw TCP, no UDP (Hysteria2/TUIC),
  because the platform only exposes the HTTPS domain.
- Free plan: 100 GB/month, 1M requests/month, US East region.
- Keep the node private; do not publish the UUID or share link.
