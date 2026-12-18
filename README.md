# LinKit

A personal toolkit for Linux software installation and system administration. Supports Ubuntu, Debian, and Amazon Linux 2023 on x86-64 and ARM64.

## Quick start

```bash
curl -fsSL https://linkit.vesialou-doc.workers.dev/init | bash
```

```bash
lk help        # same menu as lk info
lk tmuxgo
lk tmuxgo help # same as lk tmuxgo info
lk lazygit
lk lazydocker
lk docker
lk adminer
```

To view help for any tool, use `lk <name> help` or `lk <name> info`. Multiple applications can be installed with a single command, such as `lk lazygit btop`.

Initialization installs the `/usr/local/bin/lk` executable for all users. This directory must be in `PATH`. If an `lk` function was previously defined in the current shell, run `unset -f lk` to use the installed command instead.

The interactive menu requires a controlling terminal. Input is read from `/dev/tty`, so the menu also works when launched through `curl | bash`. Menu categories include Terminal Tools, Port Forwarding, and Web Administration. Select `0` to exit or press Enter to go back.

From a local copy, install multiple applications or use predefined profiles:

```bash
bash install.sh lazygit docker
bash install.sh --profile developer
bash install.sh --profile all
```

The `developer` profile includes LazyGit and Btop; `all` includes every tool in the catalog. Profiles can be combined with individual tool names. Re-running the installer skips already installed software, and individual installation failures do not stop the remaining installations. Installed applications are updated manually using their original distribution mechanisms.

The installer prefers a system package when available and otherwise uses the latest stable GitHub release. If no stable release or suitable binary is available, installation reports an error. The GitHub API may apply rate limits. Posting's stable release may not include standalone Linux binaries, in which case installation reports an error. Release downloads are verified against checksums supplied by GitHub or the release checksum file. A warning is displayed if the source provides no checksums. This verifies download integrity but does not protect against a compromised upstream source.

LinKit requires Bash, curl, standard system utilities, and root or sudo privileges. Where necessary, it installs missing dependencies through APT or DNF; `jq` is used for the GitHub API. Release binaries are installed under `/usr/local`, and the corresponding executable directory must be in `PATH`. Docker is started through systemd when available.

Adminer is accessible only at `127.0.0.1:8080`. To connect it to an existing PostgreSQL network, set `LINKIT_ADMINER_NETWORK` before launching it. Any existing container and its settings are preserved. The network must already exist.

## Catalog and releases

`catalog.tsv` is the shared source for the menu and installers. It defines each tool's name, category, description, system package, GitHub repository, and release asset pattern. A dash (`-`) indicates that a source is not available. The installers in `packages/` handle Docker, Docker Compose, and Adminer, which require custom installation logic. Profiles in `profiles/` contain tool names or `@catalog`.

When a `vX.Y.Z` tag is created, GitHub Actions builds an archive that excludes archive files already in the repository and publishes it together with its SHA-256 checksum and `bootstrap.sh`. The Worker in `worker/` forwards any valid command to the published bootstrap script; new tools do not require changes to the routing or version configuration. To use a different repository, configure `GITHUB_REPOSITORY` in `worker/wrangler.toml`. Worker changes are deployed separately. The bootstrap script downloads the latest stable release and verifies the archive against the published checksum.

## Testing

```bash
shellcheck install.sh bootstrap.sh lib/*.sh packages/*.sh tests/*.sh
bash tests/test.sh
node tests/worker.mjs  # Worker tests only; not required for LinKit users
```

Installer exit codes: `0` — success, `1` — environment or installation error, `2` — invalid arguments.
