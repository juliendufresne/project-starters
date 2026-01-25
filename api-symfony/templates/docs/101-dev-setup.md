# Developer setup

This guide is for a **developer joining an existing project**. Follow every
section in order. When you reach the end, your local Docker environment is
running and you are ready to start developing.

## 1. Prerequisites

Confirm the following tools are installed before continuing.

### Git

```bash
git --version
```

Expected: `git version 2.x.x` (any recent version is fine).

### Docker Engine and Docker Compose

```bash
docker --version
docker compose version
```

Expected: Docker Engine 24+ and Docker Compose v2+.

### mkcert

```bash
mkcert --version
```

Expected: `v1.x.x`. mkcert generates browser-trusted certificates for
`*.localhost` domains. If it is not installed, see the
[mkcert installation instructions](https://github.com/FiloSottile/mkcert#installation).
Traefik and the certificate authority are already configured by the tech lead;
you only need the `mkcert` binary to generate a certificate for your local
machine.

## 2. Clone and first-time setup

```bash
git clone <repo-url>
cd <project>
make install
```

`make install` runs `dev-tools/bin/install`, which:

- Creates or updates `.env.local` with your local `DOMAIN`, `PROJECT_NAME`,
  `HOST_UID`, and `HOST_GID`
- Generates a browser-trusted HTTPS certificate via mkcert

## 3. Start the environment

```bash
make up
```

This builds the Docker image if needed and starts the app container. Traefik is
already running (started by the tech lead); `make up` attaches the app to it.

**Verify the environment is running:**

Open `https://app.localhost` in your browser. Your browser should show the
application without a certificate warning. If the domain differs from
`app.localhost`, check the `DOMAIN` value in `.env`.

> **Custom domain:** If `.env` sets `DOMAIN` to something other than
> `app.localhost`, replace `app.localhost` in every command and URL throughout
> this guide with that value.

## 4. IDE setup

### VS Code

#### Extensions

VS Code will prompt you to install recommended extensions when you open the
project (`.vscode/extensions.json` is committed). Install all of them:

| Extension                | ID                                    | Purpose                          |
| ------------------------ | ------------------------------------- | -------------------------------- |
| PHP Intelephense         | `bmewburn.vscode-intelephense-client` | PHP IntelliSense                 |
| PHP CS Fixer             | `junstyle.php-cs-fixer`               | Auto-format PHP on save          |
| PHP Debug                | `xdebug.php-debug`                    | Xdebug integration               |
| PHPStan                  | `SanderRonde.phpstan-vscode`          | Static analysis in the editor    |
| EditorConfig for VS Code | `editorconfig.editorconfig`           | Enforce `.editorconfig` settings |

#### Settings

`.vscode/settings.json` is committed and configures all extensions automatically
— no manual configuration is needed. Notably, `php.debug.port` is already set to
`9003`.

#### Xdebug

Xdebug is installed in the container but disabled by default
(`xdebug.mode=off`). To enable it:

1. Create or open `.env.local` in the project root (this file is gitignored):

   ```bash
   echo "XDEBUG_MODE=debug" >> .env.local
   ```

2. Restart the container to apply the change:

   ```bash
   make restart
   ```

3. Create `.vscode/launch.json` with the following content (this file is not
   committed — create it yourself):

   ```json
   {
     "version": "0.2.0",
     "configurations": [
       {
         "name": "Listen for Xdebug",
         "type": "php",
         "request": "launch",
         "port": 9003,
         "pathMappings": {
           "/app": "${workspaceFolder}"
         }
       }
     ]
   }
   ```

4. Place a breakpoint in your code, then press **F5** (or open the Run and Debug
   panel and click **Listen for Xdebug**).

---

### PHPStorm

#### Project configuration

`.idea/php.xml` is committed and sets the PHP language level to 8.5. No
interpreter configuration is required beyond opening the project.

#### Plugins

Install these from **Settings -> Plugins -> Marketplace**:

| Plugin       | Notes                                                                                                                                                       |
| ------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| PHP CS Fixer | After installing: **Settings -> PHP -> Quality Tools -> PHP CS Fixer** -> set path to `vendor/bin/php-cs-fixer` and config file to `.php-cs-fixer.dist.php` |
| PHPStan      | After installing: **Settings -> PHP -> Quality Tools -> PHPStan** -> set config path to `phpstan.dist.neon`                                                 |

PHPStorm has built-in Xdebug support — no plugin needed.

#### Xdebug

1. Confirm the Xdebug port is set to `9003`: **Settings -> PHP -> Debug -> Debug
   port: 9003**.

2. Define the server: **Run -> Edit Configurations -> + -> PHP -> Servers** ->
   name it to match `DOMAIN` from `.env` (e.g. `app.localhost`), check **Use
   path mappings**, and map the local project root to `/app`.

3. Create a run configuration: **Run -> Edit Configurations -> + -> PHP Remote
   Debug**. Set **Server** to the server you just created and **IDE key** to
   `PHPSTORM`.

4. Enable Xdebug in the container:

   ```bash
   echo "XDEBUG_MODE=debug" >> .env.local
   make restart
   ```

5. Click **Start Listening for PHP Debug Connections** in the toolbar (phone
   icon), place a breakpoint, and trigger the code path.

## 5. Troubleshooting

| Symptom                        | Fix                                                |
| ------------------------------ | -------------------------------------------------- |
| Traefik not responding         | `make up` starts Traefik if it has stopped         |
| Certificate warning in browser | Re-run `make cert`, then `make up`                 |
| Container fails to start       | `make logs` — read the exact error from the output |
