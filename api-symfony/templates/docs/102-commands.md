# Commands reference

Quick-reference for all `make` targets. Scan the section header for the command
you need.

## Project setup

| Command                               | Description                                                                              | When to use                                                                                                            |
| ------------------------------------- | ---------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| `make install`                        | First-time project setup: creates `.env.local`, generates HTTPS cert, installs Git hooks | Once, immediately after cloning                                                                                        |
| `make install domain=myapp.localhost` | Same as above with a custom domain                                                       | When running alongside another instance of this project (see [103-multiple-instances.md](./103-multiple-instances.md)) |

## Container lifecycle

| Command        | Description                                                                | When to use                                                                                                                |
| -------------- | -------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| `make cert`    | Generate a browser-trusted HTTPS certificate for the configured `DOMAIN`   | After `make install`; re-run if the certificate is missing or expired                                                      |
| `make build`   | Build the Docker image                                                     | Rarely — `make up` builds automatically when needed                                                                        |
| `make up`      | Start Traefik (if stopped) and the app container; rebuilds image if needed | Start of every dev session                                                                                                 |
| `make restart` | Rebuild image, reinstall packages, and recreate containers                 | After changes to `Dockerfile`, `composer.json`, or `composer.lock`; use instead of `make up` when the image itself changed |
| `make down`    | Stop and remove app containers (Traefik stays running)                     | When freeing resources; safe to run at any time                                                                            |
| `make logs`    | Stream app container logs                                                  | Debugging runtime errors                                                                                                   |

> `up-ensure` is an internal target called automatically by other targets. It
> starts the app containers when stopped and rebuilds + recreates them when
> `ops/docker/compose.yaml`, the app `Dockerfile`, its dev config inputs, or the
> `.env` files change. It is not intended for direct use — run `make build`
> then `make up` (or `make restart`) directly to force a recreate.

## Dev-tools

The dev toolbox image (`dev-tools`) bundles tools that run outside the app
container: shellcheck and Prettier. Lint and test targets build it automatically
when needed.

| Command            | Description                                                        | When to use                                       |
| ------------------ | ------------------------------------------------------------------ | ------------------------------------------------- |
| `make tools-build` | Build the dev toolbox image from `ops/docker/dev-tools/Dockerfile` | After modifying `ops/docker/dev-tools/Dockerfile` |

> `tools-ensure` is an internal target called automatically by lint and test
> targets. It builds the dev toolbox image when it is missing and rebuilds it
> when `ops/docker/dev-tools/Dockerfile` or the `.env` files change. It is not
> intended for direct use — run `make tools-build` directly to force a rebuild.

## Quality / lint

| Command              | Description                                         | When to use                      |
| -------------------- | --------------------------------------------------- | -------------------------------- |
| `make lint-shell`    | Run `shellcheck` on all scripts in `dev-tools/bin/` | After editing any shell script   |
| `make lint-prettier` | Check formatting of YAML and JS files with Prettier | After editing any of those types |

## Auto-fix

| Command             | Description                                     | When to use                                      |
| ------------------- | ----------------------------------------------- | ------------------------------------------------ |
| `make fix-prettier` | Format YAML and JS files in place with Prettier | After writing or editing any of those file types |

## Test

| Command                 | Description                                                 | When to use                       |
| ----------------------- | ----------------------------------------------------------- | --------------------------------- |
| `make test-shell`       | Run the shellspec suite for all scripts in `dev-tools/bin/` | After editing shell scripts       |
| `make test-shell-focus` | Run only shellspec examples prefixed with `f`               | Focused debugging of a shell test |

## Coverage

| Command               | Description                                  | When to use                  |
| --------------------- | -------------------------------------------- | ---------------------------- |
| `make coverage-shell` | Run shellspec with kcov coverage for scripts | Checking shell test coverage |

## Misc

| Command     | Description                                       | When to use                          |
| ----------- | ------------------------------------------------- | ------------------------------------ |
| `make help` | Show all available make targets with descriptions | Quick reminder of available commands |
