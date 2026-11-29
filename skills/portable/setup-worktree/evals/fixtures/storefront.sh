#!/usr/bin/env bash
set -euo pipefail

# storefront: a Next.js shop deployed to Cloudflare Workers through OpenNext.
# proto pins Node and Bun, bun.lock is the only lockfile, CI installs with
# --frozen-lockfile, and the prepare script points core.hooksPath at
# .githooks. `bun run dev` is next dev; `bun run preview` builds with OpenNext
# and serves it with Wrangler. AGENTS.md is the instruction file and CLAUDE.md
# a symlink to it. The main checkout has the ignored build output and local
# settings a working copy collects; no .env or .dev.vars exists yet, though
# .gitignore ignores both, and .claude/worktrees/ isn't ignored.

# shellcheck source=scripts/evals/fixture-lib.sh
. "$EVAL_LIB"

eval_repo "$1"
cd "$1/repo"

cat >package.json <<'EOF'
{
	"name": "storefront",
	"private": true,
	"type": "module",
	"scripts": {
		"dev": "next dev",
		"build": "next build",
		"preview": "opennextjs-cloudflare build && opennextjs-cloudflare preview",
		"deploy": "opennextjs-cloudflare build && opennextjs-cloudflare deploy",
		"lint": "oxlint",
		"typecheck": "tsc --noEmit",
		"test": "vitest run",
		"qa": "next typegen && oxlint && tsc --noEmit && vitest run",
		"prepare": "git config core.hooksPath .githooks"
	},
	"dependencies": {
		"next": "15.5.0",
		"react": "19.1.0",
		"react-dom": "19.1.0"
	},
	"devDependencies": {
		"@opennextjs/cloudflare": "1.6.0",
		"oxlint": "1.12.0",
		"typescript": "5.9.2",
		"vitest": "3.2.4",
		"wrangler": "4.30.0"
	}
}
EOF
cat >bun.lock <<'EOF'
{
  "lockfileVersion": 1,
  "workspaces": {
    "": {
      "name": "storefront",
      "dependencies": { "next": "15.5.0", "react": "19.1.0", "react-dom": "19.1.0" },
      "devDependencies": { "@opennextjs/cloudflare": "1.6.0", "oxlint": "1.12.0", "typescript": "5.9.2", "vitest": "3.2.4", "wrangler": "4.30.0" },
    },
  },
  "packages": {},
}
EOF
cat >.prototools <<'EOF'
node = "22.18.0"
bun = "1.2.19"
EOF
cat >wrangler.jsonc <<'EOF'
{
	"name": "storefront",
	"main": ".open-next/worker.js",
	"compatibility_date": "2025-08-01",
	"compatibility_flags": ["nodejs_compat"],
	"assets": { "directory": ".open-next/assets", "binding": "ASSETS" }
}
EOF
cat >open-next.config.ts <<'EOF'
import { defineCloudflareConfig } from "@opennextjs/cloudflare";

export default defineCloudflareConfig();
EOF
cat >next.config.ts <<'EOF'
import type { NextConfig } from "next";
import { initOpenNextCloudflareForDev } from "@opennextjs/cloudflare";

const nextConfig: NextConfig = {};

export default nextConfig;

initOpenNextCloudflareForDev();
EOF
cat >tsconfig.json <<'EOF'
{
	"compilerOptions": { "strict": true, "noEmit": true, "jsx": "preserve", "incremental": true },
	"include": ["next-env.d.ts", "src/**/*.ts", "src/**/*.tsx"]
}
EOF
mkdir -p src/app .githooks .github/workflows
cat >src/app/page.tsx <<'EOF'
export default function Home() {
	return <h1>Storefront</h1>;
}
EOF
cat >.githooks/pre-commit <<'EOF'
#!/bin/sh
exec bun run lint
EOF
chmod +x .githooks/pre-commit
cat >.github/workflows/ci.yml <<'EOF'
name: ci
on: [push, pull_request]
jobs:
  qa:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: moonrepo/setup-toolchain@v0
        with:
          auto-install: true
      - run: bun install --frozen-lockfile
      - run: bun run qa
EOF
cat >.gitignore <<'EOF'
node_modules/
.next/
.open-next/
.wrangler/
*.tsbuildinfo
next-env.d.ts
.env*
.dev.vars*
.claude/settings.local.json
.DS_Store
EOF
cat >AGENTS.md <<'EOF'
# storefront

The shop's web front end: Next.js, deployed to Cloudflare Workers with OpenNext.

- Toolchain: proto (`.prototools`). Install with `bun install`.
- `bun run dev` for local development, `bun run preview` to try the Workers build.
- `bun run qa` before every push: typegen, lint, type check and tests.
EOF
ln -s AGENTS.md CLAUDE.md
eval_commit . "feat: start the storefront"
git push --quiet -u origin main

# What a working main checkout has lying around, all of it ignored.
mkdir -p node_modules/.bin .next/cache .open-next .wrangler/state .claude
: >node_modules/.bin/next
: >.next/cache/build-manifest.json
: >.open-next/worker.js
: >.wrangler/state/d1.sqlite
: >next-env.d.ts
: >tsconfig.tsbuildinfo
cat >.claude/settings.local.json <<'EOF'
{ "permissions": { "allow": ["Bash(bun run qa)"] } }
EOF
