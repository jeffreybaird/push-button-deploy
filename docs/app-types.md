# App types

[← Docs index](index.md) · push-button-deploy

Choose a web service, CLI, library or native Mac app.

## The four types

The **app type** is the *shape* of the thing being built, and therefore what
infrastructure it needs. The **language** is what it is written in, within that
shape. Each stack also has a **framework** name — `sinatra`,
`ruby-cli`, `zola` — which is what `FRAMEWORK` takes.

| | `--service` (default) | `--cli` | `--no-droplet` (alias `--library`) | `--macos` |
|---|---|---|---|---|
| What it is | a web app served over HTTPS | a command-line program | a reusable package | a native macOS app |
| Languages | `elixir`, `ruby`, `static`, `typescript` | `elixir`, `ruby`, `bash`, `typescript` | `elixir` | `rust` |
| Frameworks | `phoenix`, `sinatra`, `rails`, `zola`, `react` | `escript`, `ruby-cli`, `bash-cli`, `ts-cli` | `mix` | `rust-macos` |
| Droplet, DNS, TLS | yes | **none** | **none** | **none** |
| Database | `postgres` / `sqlite` / none | **none** | **none** | **none** |
| Container registry | yes (except `zola` and `react`) | **none** | **none** | **none** |
| PR staging | GitHub dynamic services only; one shared slot per app | **none** | **none** | **none** |
| Credentials needed | DO + DNSimple + Spaces + SSH | **code host only** | **code host only** | **code host only** |
| Local tools | service tools in [Prerequisites](prerequisites.md), plus `mix` for Phoenix | `git`, `curl`, Python 3.11+, `gh` or `jq` | same as CLI | same as CLI for generation |
| Pipeline | `deploy.yml` | `ci.yml` | `ci.yml` | `ci.yml` |
| The bootstrap ends when | `https://<domain>` answers | CI goes green | CI goes green | CI uploads a zipped `.app` and goes green |
| Teardown | owned infrastructure and image repository; tenant scope is smaller | optional remote-repo deletion | optional remote-repo deletion | optional remote-repo deletion |

Workflows live under `.github/workflows/` or `.gitea/workflows/` for the chosen
provider. Every stack gets the managed [agent-doc lifecycle](claude-docs.md).

The droplet-free types (`cli`, `library`, `macos`) are a genuinely smaller run: eight
steps instead of sixteen, no Terraform, no `doctl`, no SSH, and preflight asks
for the code host and nothing else. You can stand up a CLI on a laptop that has
never heard of DigitalOcean.

## Build a Rust app for macOS

Run this from the Push Button Deploy checkout to create a Cargo project, push
it to a new repository and wait for a build.

```bash
./bootstrap.sh --macos rust ~/src/desk-notes
```

Start the directory name with a lowercase letter. Use lowercase letters and
digits, with hyphens or underscores between words. Avoid Cargo's output
directory names `build`, `deps`, `examples` and `incremental`.
Bootstrap needs Python 3.11+ and the
usual [code-host tools](prerequisites.md#droplet-free-runs-need-far-less).
Only the build needs a Mac. The CI run tests the project and archives the
app with `ditto` so the executable retains its permissions. Download
`macos.zip` from the GitHub Actions run or find it inside the `macos-app`
artifact on Gitea.

To try the starter locally without creating a repository, run the following
on a Mac with Xcode Command Line Tools and stable Rust installed.

```bash
./scripts/new-rust-macos.sh ~/src/desk-notes
cd ~/src/desk-notes
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --all-features --no-deps --locked -- -D warnings -F unsafe_code
cargo test --workspace --locked
bash scripts/build-macos.sh
open dist/desk-notes.app
```

The starter opens a native AppKit dialog. The build targets the Mac's
architecture and uses an ad hoc signature for development. Public distribution
requires separate Developer ID signing and notarization. Gatekeeper may block
a downloaded development build.

You can run bootstrap on the locally generated project later. Bootstrap checks
`Cargo.toml`, `src/main.rs` and `scripts/build-macos.sh` before adopting an existing
project. It preserves your source and build script, refreshes the selected
provider's `ci.yml` and stages local changes. Review your edits before running it.

GitHub uses [`macos-latest`](https://docs.github.com/en/actions/reference/runners/github-hosted-runners).
For Gitea, register a dedicated Mac runner with the
[`macos:host` label](https://docs.gitea.com/runner/labels/), rustup,
Xcode Command Line Tools and Node.js for JavaScript actions. Use a current
Gitea runner with [artifact action support](https://docs.gitea.com/runner/cache/#artifacts)
enabled and its cache server reachable from the job.
Limit it to trusted repositories because jobs run directly on the Mac.
The generated Gitea workflow skips pull requests.

### Rust build checks

Fresh Mac apps forbid unsafe Rust in the Cargo package and binary crate.
GitHub and Gitea run formatting and Clippy with a separate `-F unsafe_code`
check before tests and packaging. Install the matching components locally with
`rustup component add rustfmt clippy`. Third-party crates can use unsafe code
internally. Review those dependencies and test any additional feature combinations.

For an older app, [update the guidance](claude-docs.md#rust-macos-guidance).
Merge `unsafe_code = "forbid"` into the `[lints.rust]` section of `Cargo.toml`
and add `#![forbid(unsafe_code)]` to the top of the crate root. If the project
inherits workspace lints, set the rule in `[workspace.lints.rust]` and check
each member's inheritance. Review the provider template against your existing
`ci.yml` and apply the checks above. Bootstrap refreshes that workflow on a
full run and stages local changes. A guidance update alone never rewrites it.

## Selecting a type

There are four ways to pick, resolved in this precedence order.

### 1. A type flag

Each type flag accepts a language as a separate argument or with `=`.

```bash
./bootstrap.sh --cli ruby ~/src/mytool     # or --cli=ruby, or --cli --lang ruby
./bootstrap.sh --service ~/src/myapp        # the default, stated explicitly
./bootstrap.sh --help                       # the full list, rendered from the registry
```

### 2. A bare framework name

Because framework names are unique across the whole registry, naming one on its
own also picks the type:

```bash
FRAMEWORK=zola ./bootstrap.sh ~/src/myblog  # 'zola' belongs to service, so this is a service
```

A bare **language** does not pick a type: `FRAMEWORK=ruby` is ambiguous (Ruby
builds Sinatra and Rails services *and* a gem-layout CLI) and the tool fails with a
message naming both, rather than guessing.

For Ruby services, `--service ruby` keeps Sinatra as the default. Select Rails
explicitly with `FRAMEWORK=rails`; `LANGUAGE=ruby` may accompany that choice.

### 3. `--no-droplet` as a constraint

`--no-droplet` is a **constraint**, not a type of its own. It asserts "whatever
this is, it provisions no droplet."

- On its own it builds the default droplet-free type — a `library`.
- Alongside `--cli` or `--macos` it is already satisfied and does nothing.
- Against `--service` it **fails** rather than half-applying:

```
$ ./bootstrap.sh --no-droplet --service
bootstrap: --no-droplet conflicts with app type 'service' (a web app on its own droplet, ...).
       A 'service' is served from a droplet — there is no droplet-free variant of it.
       Drop the type flag (--no-droplet on its own builds a library), or name a
       droplet-free type: --cli, --library, --macos
```

"Deploy my Phoenix app without a server" and "build me a library instead" are
different requests, and guessing between them would hand you an app you didn't
ask for.

### 4. The default

With no type flag, no framework and no `--no-droplet`, the type is `service` —
what every app built before app types existed still gets.

## The interactive walkthrough

`--interactive` (short `-i`) picks the type and stack by menu instead of flags,
rendered from the registry so it always matches what is installed:

```bash
./bootstrap.sh -i ~/src/myapp
```

```
==> interactive setup — Enter accepts the [default] shown at each step

What are you building?
  *1) service    a web app on its own droplet, served over HTTPS
   2) cli        a command-line program — built, tested and packaged by CI
   3) library    a reusable package — built and tested by CI
   4) macos      a native macOS app — tested and packaged on a Mac by CI
choice [service]: 2

Which language?
  *1) elixir     one self-contained executable, via mix escript.build
   2) ruby       a gem-layout CLI on OptionParser, installable with gem install
   3) bash       a dependency-free shell CLI, shellcheck-clean
   4) typescript a Node CLI on node:util parseArgs, installable with npm i -g
choice [elixir]: ruby
...
```

Enter accepts the `[default]` (marked `*`); a menu choice takes either the number
or the name. The menu is rendered from the registry, so a stack added there shows
up here with no extra work. For a service it goes on to ask about the code host,
database, staging and tenancy — and can also tailor the
[agent docs](claude-docs.md) the app gets where framework templates are available.

## How to choose

- **Serving something over HTTP?** You want a `service`. Choose the framework in
  [Frameworks](frameworks.md) and the database in [Databases](databases.md).
- **Shipping a command people run?** You want a `cli`. Pick the language on the
  `--cli` flag; every stack ships real argument parsing (`--flag value`,
  `--help`, `--version`, exit codes) over its language's standard option parser.
- **Building a desktop app for a Mac?** Use [`--macos rust`](#build-a-rust-app-for-macos).
- **Publishing a reusable package?** You want a `library` (`--no-droplet`).
  Today that is `mix`, an Elixir library.

Whatever you pick, the repo creation, pipeline wiring and one-command flow are
the same. See the [Reference](reference.md) for every flag and env var.
