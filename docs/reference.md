# Reference

[← Docs index](index.md) · push-button-deploy

Commands and their flags, the `scripts/` and `infra-*/` layout, costs and the
security model. For the main configuration variables see
[Prerequisites](prerequisites.md); for how the pieces fit, [Concepts](concepts.md).

## Commands

### `bootstrap.sh`

Stand up an app, its repo and its pipeline. `app_dir` defaults to `.`.

```bash
./bootstrap.sh [options] [app_dir]
```

| Option | Meaning |
|---|---|
| `--check` | verify prerequisites and exit; provisions nothing |
| `--interactive`, `-i` | prompt step by step for every choice, then deploy |
| `--docs` | guided agent-doc configuration only — provisions nothing (delegates to `claude-docs.sh`) |
| `--host <dir>` | tenant mode: deploy onto the droplet `<dir>`'s app already owns |
| `--lang <language>` | which language, within the app type (also `--cli=ruby`, `--cli ruby`) |
| `--service` / `--cli` / `--library` / `--macos` | pick the app type; each takes its language as `--cli ruby` or `--cli=ruby` |
| `--no-droplet` | build something that provisions no droplet (a library on its own) |
| `--help`, `-h` | usage, rendered from the app-type registry |

Selection can also come from the environment: `APP_TYPE`, `FRAMEWORK`,
`LANGUAGE`. See [App types](app-types.md).

### `agent-docs.sh`

Manage shared guidance and agent workflow files for an explicit application path.
Python 3.11 or newer is required. Full guide: [Agent docs](claude-docs.md).

```bash
./agent-docs.sh check /path/to/app
./agent-docs.sh diff /path/to/app
./agent-docs.sh update /path/to/app
./agent-docs.sh configure /path/to/app --framework phoenix
```

`check` and `diff` are read-only. `update` retains the installed selection;
`configure` changes it. `--all` on `configure` resets optional selections.
Local project rules belong in `.docs/project-guidance.md`.

| Option | Meaning |
|---|---|
| `--framework <name>` | one of the eight stack names in [App types](app-types.md); otherwise use recorded framework or infer from a recognized marker |
| `--app-type <type>` | optional type assertion; must match the framework |
| `--skip-module <basename.md>` | repeat to set the complete optional-module skip list |
| `--skip-agent <basename.md>` | repeat to set the complete starter-agent skip list |
| `--no-setup` | omit optional template setup; workflow guards/auditing remain |
| `--hook format` | choose the formatter-hook variant where provided |
| `--all` | reset configuration choices to defaults |
| `--json` | emit status and changed/removed/drift file lists |

`check`/`diff` return 0 for current, 1 for action needed, and 2 for errors.
`update`/`configure` return 0 on success and 2 on errors or blocked drift.
Use `configure` to change an installed selection. For workflow-only registered
repositories, see [the compatibility CLI](../scripts/agent-workflow/MAINTENANCE.md).

### `claude-docs.sh`

Compatibility frontend for the same managed agent-docs lifecycle. Provisions
nothing. `app_dir` defaults to `.`. Full guide: [Agent docs](claude-docs.md).

```bash
./claude-docs.sh [options] [app_dir]
```

| Option | Meaning |
|---|---|
| `--framework`, `-f <name>` | `phoenix` / `sinatra` / `rails` / `zola` / `react`; inferred from the marker file when omitted |
| `--all` | non-interactive; include everything initially, retain installed choices on reruns |
| `--help`, `-h` | usage |

### `teardown.sh`

Destroy what a bootstrap created. Confirms by having you type the project name.

```bash
./teardown.sh [--plan] [--yes] [--delete-repo] [app_dir]
```

| Option | Meaning |
|---|---|
| `--plan` | preview selected operations without remote requests, credentials, or changes |
| `--yes` | skip the type-the-project-name confirmation |
| `--delete-repo` | also delete the code-host repo (the local directory is never touched) |

See [Operations](operations.md) for the teardown walkthrough and the manual
`terraform destroy` order.

### `bootstrap-gitea.sh` / `teardown-gitea.sh`

Stand up (or destroy) a self-hosted Gitea instance + its Actions runner. Full
guide: [Gitea](gitea.md).

```bash
./bootstrap-gitea.sh [--check] [--replace-droplet]
./teardown-gitea.sh [--yes]
```

| Option | Meaning |
|---|---|
| `--check` | verify prerequisites and exit |
| `--replace-droplet` | recreate the droplet instead of resizing (keeps the data volume, IP, certs, runner registration) |
| `--yes` (teardown only) | skip the project-name confirmation; there is no Gitea teardown `--plan` flag |

## `scripts/`

| Script | Role |
|---|---|
| `app-types.sh` | the app-type × framework registry (sourced) |
| `app-meta.sh` | parse `APP_NAME` / `APP_MODULE` from `mix.exs` (sourced + runnable) |
| `provider.sh` | code-host + CI abstraction (GitHub vs Gitea) (sourced) |
| `tfstate.sh` | Spaces state-bucket bootstrap, shared by both bootstrap scripts (sourced) |
| `prompt.sh` | interactive prompt primitives (sourced) |
| `claude-docs.sh` | sourced compatibility library; bundled templates route into the unified lifecycle |
| `agent-workflow/lifecycle.py` | app-local docs rendering, selections, drift detection, and update planning behind `agent-docs.sh` |
| `agent-workflow/workflow.py` | registered-repository `check` / `diff` / `apply` compatibility CLI |
| `inject-skill-docs.sh` | Phoenix: inject deps + Claude docs (runnable) |
| `new-sinatra-app.sh` / `new-rails-app.sh` / `new-zola-site.sh` / `new-react-app.sh` | scaffold + inject docs for those frameworks |
| `new-mix-app.sh` / `new-ruby-cli.sh` / `new-bash-cli.sh` / `new-ts-cli.sh` | CLI / library scaffolds |
| `new-rust-macos.sh` | [Rust macOS scaffold and local bundle builder](app-types.md#build-a-rust-app-for-macos) |
| `sync-infra.sh` | re-seed an app's `infra/` from the templates |
| `ensure-db-tls.sh` / `ensure-release-task.sh` | Phoenix release prep helpers |
| `verify-isolation.sh` | assert a destroy plan touches only disposable compute |

## Terraform roots

The `infra-*/` directories here are **templates**; the bootstrap copies them into
`<app_dir>/infra/{state,persistent,app}` (or `infra/tenant` for a tenant) and runs
Terraform from there, so an app's infrastructure is versioned alongside its code.

| Root | Owns | Lifecycle |
|---|---|---|
| `infra-state` | the Spaces bucket that stores the other roots' state | its own state is local (chicken/egg) |
| `infra-persistent` | VPC, reserved IP, optional managed Postgres, DNS records, the DO project | separate state; reserved IP and DB cluster have `prevent_destroy` |
| `infra-app` | droplet, reserved-IP assignment, firewall | disposable compute; destroying it also loses local volumes, including SQLite data |
| `infra-tenant` | tenant production and optional staging DNS records | reads the host's state for IP/firewall |
| `infra-gitea` | the self-hosted Gitea host (its own combined root) | applied directly, not per-app |

For manual Terraform runs, `cd` into the app and export the same env vars plus
`AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY` set to the Spaces keypair (the S3
backend reads those names). Each app's `infra/README.md` documents this.

## Costs (approximate, monthly)

Estimates below are for the listed sizes, excluding taxes and overages. Check
current DigitalOcean pricing for [Droplets](https://www.digitalocean.com/pricing/droplets),
[databases](https://www.digitalocean.com/pricing/managed-databases),
[Spaces](https://www.digitalocean.com/pricing/spaces-object-storage),
[registry](https://www.digitalocean.com/pricing/container-registry), and
[reserved IPs](https://docs.digitalocean.com/products/networking/reserved-ips/details/pricing/)
before provisioning.

| Item | Cost |
|---|---|
| Droplet `s-1vcpu-1gb` | ~$6 |
| Managed Postgres `db-s-1vcpu-1gb` | ~$15 (SQLite apps: $0) |
| Spaces subscription | ~$5 |
| Container registry (starter tier) | free — one repository; a second containerized app needs Basic (~$5) |
| Reserved IP | free while assigned |
| DNSimple | your subscription |
| Self-hosted Gitea (optional) | droplet ~$6 + 40GB volume ~$4; sized for CI load |

Static (`zola` and `react`) apps push no image and use no registry repository — the cheapest
thing to add to an existing droplet. See [Databases](databases.md) for the
SQLite-vs-Postgres cost tradeoff.

## Security model

- Secrets reach the droplet only over SSH at deploy time (`.env`, mode 600).
  Nothing secret is in cloud-init, droplet metadata, or the image.
- Port 22 is restricted to your CIDR; on GitHub, CI gets a temporary per-run
  `/32` exception that's revoked even on failure. On Gitea the runner's IP is
  allow-listed once (see [Gitea](gitea.md)).
- Managed Postgres uses its private-VPC endpoint; its firewall trusts the droplet's **tag**,
  not its ID; connections are TLS with full certificate verification against the
  cluster CA.
- The DO API token is shared with the app repo's Actions secrets (registry +
  firewall ops). Scope it accordingly and rotate it if the repo's secret store is
  ever in doubt.
- App-specific runtime variables travel the same way: the `APP_ENV` Actions
  secret (`KEY=VALUE` lines) is appended to `.env` by every deploy, rollback and
  staging run. See [Operations → Set app-specific runtime variables](operations.md#set-app-specific-runtime-variables).
