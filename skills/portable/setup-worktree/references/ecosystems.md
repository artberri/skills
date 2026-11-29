# Ecosystems: installs and ports

Starting points for what to look for, not answers: the project's CI, scripts and configs win over this table, and defaults move between versions, so confirm each one against the project's files or the tool's `--help`.

## Installs

| Lockfile | Install as CI does | Dependencies land in | Notes |
| --- | --- | --- | --- |
| `package-lock.json` | `npm ci` | `node_modules/` | Runs the root `prepare` script. |
| `pnpm-lock.yaml` | `pnpm install --frozen-lockfile` | `node_modules/` (links into the shared pnpm store) | `packageManager` in `package.json` pins pnpm through Corepack. |
| `yarn.lock`, no `.yarnrc.yml` | `yarn install --frozen-lockfile` | `node_modules/` | Yarn 1. |
| `yarn.lock` with `.yarnrc.yml` | `yarn install --immutable` | `node_modules/` or `.pnp.cjs` | Yarn 2+; `.yarn/cache` may be committed. |
| `bun.lock`, `bun.lockb` | `bun install --frozen-lockfile` | `node_modules/` | Runs the root package's lifecycle scripts. |
| `uv.lock` | `uv sync --frozen` (or `--locked`) | `.venv/` | uv also installs the Python that `.python-version` or `requires-python` asks for. |
| `poetry.lock` | `poetry install --no-interaction` (`poetry sync` in Poetry 2) | a venv in Poetry's cache, or `.venv/` with `virtualenvs.in-project` | |
| `pdm.lock` | `pdm install --frozen-lockfile` | `.venv/` | |
| `requirements*.txt` | `python -m venv .venv` then `.venv/bin/pip install -r requirements.txt` | `.venv/` | Copy the venv's name from the docs or CI. |
| `Gemfile.lock` | `BUNDLE_FROZEN=true bundle install` | Bundler's gem path, or `vendor/bundle` when configured | Read `bin/setup` before reusing it: it often prepares a database the main checkout shares. |
| `go.sum` | `go mod download` | the shared module cache | No folder per worktree, so "dependencies present" is always true. A `toolchain` line in `go.mod` makes Go fetch that version. |
| `Cargo.lock` | `cargo fetch --locked` | the shared registry; builds go to `target/` | `rust-toolchain.toml` makes rustup fetch the toolchain. |
| `composer.lock` | `composer install --no-interaction` | `vendor/` | |
| `mix.lock` | `mix deps.get` | `deps/`, `_build/` | |

In a monorepo, one install at the root usually covers every workspace; a repo with several ecosystems (a JS front end and a Python API) needs each install, in the order CI runs them.

## Toolchains

| Pins in | Install with | Notes |
| --- | --- | --- |
| `.prototools` | `proto install` | Installs every pinned tool that is missing. |
| `mise.toml`, `.mise.toml`, `.tool-versions` | `mise install` | |
| `.tool-versions` | `asdf install` | When the project uses asdf rather than mise. |
| `.nvmrc`, `.node-version` | `fnm install` | nvm is a shell function a script can't call: compare `node --version` and stop with `nvm install` as the command to run. |
| `volta` in `package.json` | nothing | Volta switches on its own. |

## Ports

| Server | Default | Move it with | Also listens on |
| --- | --- | --- | --- |
| Next.js (`next dev`, `next start`) | 3000 | `-p <port>`, `PORT` | |
| Vite dev / preview | 5173 / 4173 | `--port <port>` (add `--strictPort` to fail instead of moving on) | HMR on the same port unless `server.hmr.port` sets one |
| Angular | 4200 | `--port <port>` | |
| Astro | 4321 | `--port <port>` | |
| Nuxt | 3000 | `--port <port>`, `PORT` | |
| Storybook | 6006 | `-p <port>` | |
| Wrangler (`wrangler dev`) | 8787 | `--port <port>`, `dev.port` in its config | inspector 9229 (`--inspector-port <port>`, `dev.inspector_port`) |
| Node with `--inspect` | 9229 | `--inspect=<port>` | |
| Rails (Puma) | 3000 | `-p <port>`, `PORT` | |
| Django `runserver` | 8000 | `runserver <port>` | |
| Flask | 5000 | `--port <port>`, `FLASK_RUN_PORT` | |
| Uvicorn, `fastapi dev` | 8000 | `--port <port>` | |
| debugpy | 5678 | `--listen <port>` | |
| Phoenix | 4000 | usually `PORT`, read in `config/dev.exs` | |
| Laravel `artisan serve` | 8000 | `--port=<port>` | its Vite dev server, 5173 |
| Hugo / Jekyll | 1313 / 4000 | `--port <port>` | |
| Metro (React Native, Expo) | 8081 | `--port <port>` | |

A wrapper (an npm script, a `Makefile` target, a framework's own CLI around another tool) may or may not pass a flag through: after `npm run <script> -- --port 1234` the flag reaches the last command of the script only, and a CLI that runs another tool passes along only what it documents.

## Docker Compose

- **Host ports** in `ports:` clash between copies. They move only when the file interpolates them (`"${DB_PORT:-5432}:5432"`); when it doesn't, say so in the caveat rather than editing the file unasked.
- **The project name** defaults to the folder's name, so a worktree's containers and named volumes are its own, unless the file sets a top-level `name:` or `container_name:`, or an env file sets `COMPOSE_PROJECT_NAME`; then both copies use the same containers and data.
- **Env files** that point at `localhost:<port>` make a worktree use the main checkout's database or cache whenever its own isn't running: shared state worth a caveat.
