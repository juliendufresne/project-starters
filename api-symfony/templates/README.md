# Symfony API

Symfony 8 REST API running on FrankenPHP, backed by PostgreSQL.

## Prerequisites

| Tool           | Version |
| -------------- | ------- |
| Git            | 2.x+    |
| Docker Engine  | 24+     |
| Docker Compose | v2+     |
| Make           | any     |
| mkcert         | 1.x+    |

## Quick start

```bash
git clone <repo-url>
cd <project>
make install
make up
```

The application is available at `https://app.localhost` once `make up`
completes.

## Essential commands

| Command     | Description                                              |
| ----------- | -------------------------------------------------------- |
| `make up`   | Start Traefik (if stopped) and the app server            |
| `make lint` | Run all linters (shell, PHP, PHPStan, Deptrac, Prettier) |
| `make fix`  | Auto-fix formatting and code style                       |
| `make test` | Run the full test suite                                  |

## Tech stack

| Layer     | Technology         |
| --------- | ------------------ |
| Language  | PHP 8.5            |
| Framework | Symfony 8          |
| Runtime   | FrankenPHP (Caddy) |
| Database  | PostgreSQL         |
