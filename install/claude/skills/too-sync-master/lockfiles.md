# Lockfile regeneration

| Lockfile                  | Regenerate                                |
| ------------------------- | ----------------------------------------- |
| `package-lock.json`       | `npm install --package-lock-only`         |
| `pnpm-lock.yaml`          | `pnpm install --lockfile-only`            |
| `yarn.lock` (Berry, v2+)  | `yarn install --mode=update-lockfile`     |
| `yarn.lock` (Classic, v1) | `yarn install --ignore-scripts`           |
| `bun.lock`, `bun.lockb`   | `bun install --lockfile-only`             |
| `Cargo.lock`              | `cargo update --workspace`                |
| `go.sum`                  | `go mod tidy`                             |
| `poetry.lock`             | `poetry lock` (Poetry < 2: `--no-update`) |
| `uv.lock`                 | `uv lock`                                 |
| `Pipfile.lock`            | `pipenv lock`                             |
| `Gemfile.lock`            | `bundle lock`                             |
| `composer.lock`           | `composer update --lock`                  |
