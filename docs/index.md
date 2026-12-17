# push-button-deploy documentation

One command creates a web service, CLI, library or Rust macOS app.
Services deploy to an HTTPS droplet. The other app types build and test in CI.
All app types receive managed agent guidance with a separate update lifecycle.

This is the full guide. The [README](../README.md) is the short overview; start
there if you just want the pitch and a three-command quickstart.

## Start here

- **New to the tool?** Read [Concepts](concepts.md) for the mental model, then
  follow the [Quickstart worked example](quickstart.md).
- **Just want it running?** [Prerequisites](prerequisites.md) →
  [Quickstart](quickstart.md).
- **Looking up a flag or env var?** [Reference](reference.md).
- **Something broke?** [Troubleshooting](troubleshooting.md).

## "I want to…"

| Task | Go to |
|---|---|
| Understand how it all fits together | [Concepts](concepts.md) |
| Install the tools and set my credentials | [Prerequisites](prerequisites.md) |
| Stand up my first app, step by step | [Quickstart](quickstart.md) |
| Build a CLI or a library | [App types](app-types.md) |
| Build a native Rust app for macOS | [Mac app quickstart](app-types.md#build-a-rust-app-for-macos) |
| Choose Phoenix vs Sinatra vs Rails vs Zola | [Frameworks](frameworks.md) |
| Choose SQLite vs Postgres | [Databases](databases.md) |
| Get a staging environment on every pull request | [Staging](staging.md) |
| Put a second app on a droplet I already have | [Tenancy](tenancy.md) |
| Use self-hosted Gitea instead of GitHub | [Gitea](gitea.md) |
| Generate, configure, or update an app's agent docs | [Agent docs](claude-docs.md) |
| Deploy a change, roll back, or tear down | [Operations](operations.md) |
| Fix an error or answer a "why did it…" | [Troubleshooting](troubleshooting.md) |
| Look up every command, flag, script and cost | [Reference](reference.md) |

## All pages

| Page | What it covers |
|---|---|
| [Concepts](concepts.md) | Architecture and mental model: app types × frameworks, the Terraform roots, blue/green, Caddy, lifecycle isolation |
| [Prerequisites](prerequisites.md) | Required tools, accounts and credentials, the full `.env` reference, `--check` |
| [Quickstart](quickstart.md) | A single service from empty directory to live HTTPS, step by step — plus a droplet-free quickstart |
| [App types](app-types.md) | `service` / `cli` / `library` / `macos`, the language↔framework table, and interactive selection |
| [Frameworks](frameworks.md) | Phoenix, Sinatra, Rails and Zola specifics — generation, CI gate, migrations, image/release |
| [Databases](databases.md) | SQLite (Litestream) vs managed Postgres — tradeoffs and conversion caveats |
| [Staging](staging.md) | Per-PR staging environments — how they work and how to turn them off |
| [Tenancy](tenancy.md) | Several apps on one droplet — host apps and tenants |
| [Gitea](gitea.md) | Self-hosted Gitea as code host and CI engine |
| [Agent docs](claude-docs.md) | Agent documentation and workflow installation, configuration, and updates |
| [Operations](operations.md) | Day-2: deploy, watch, roll back, set app variables, recreate, add an app, tear down |
| [Troubleshooting](troubleshooting.md) | Symptom → fix table and FAQ |
| [Reference](reference.md) | Commands, flags, env vars, scripts, Terraform roots, costs, security |

### Implementation and maintenance

- [Repository tests](../test/README.md) — offline coverage and its limits.
- [Bootstrap modules](../scripts/bootstrap/README.md), [provider adapters](../scripts/providers/README.md),
  [deployment helpers](../deploy/ci/README.md), [teardown](../scripts/teardown/README.md),
  and [Terraform backends](../scripts/terraform-backend.md).
- [Shared workflow maintenance](../scripts/agent-workflow/MAINTENANCE.md) — releases
  and the registered-repository compatibility CLI.
- [Migration evidence](agent-workflow-migration.md) and [security review](agent-workflow-security-review.md)
  — dated records, not live status monitors.

`DIRECTIONS.md` and archived version-one test contracts are historical. Generated
app guidance under `app-template*/` contains architectural patterns and examples;
those examples do not mean bootstrap has implemented every feature described.

---

### Conventions used in these docs

- Commands are shown exactly as you run them from the repo root; `<app_dir>`,
  `<domain>` and the like are placeholders you replace.
- Every how-to states its **goal**, the **commands**, **what happens**, and how
  to **verify** it worked.
- "Service" means a web app on a droplet; "droplet-free" means a `--cli`, `--macos` or
  `--no-droplet` build that provisions no infrastructure.
