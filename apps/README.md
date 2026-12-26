# Custom Self-Hosted Apps (`apps/`)

Put any of your own Docker Compose projects in a subfolder here, for example:

```text
apps/
├── example-web/
│   └── docker-compose.yml
└── my-bot/
    └── docker-compose.yml
```

Then manage and monitor them right from the terminal with `pi-ctl`:

```bash
pi-ctl containers   # -> 4) Manage custom apps in ./apps/
```

Attach services to the external `pi_net` network so they can talk to other containers and Caddy reverse proxy.
