# Mise Runtime Manager

Manjikaze includes [mise](https://mise.jdx.dev/), a runtime version manager that replaces tools like asdf, nvm, pyenv, rbenv, etc.

## What is mise?

Mise is a single tool that manages multiple programming language runtimes and tooling. It's compatible with asdf plugins and has features to manage environment variables per project.

## Default Configuration

Manjikaze gives every shell these versions:

- Node.js 24
- Python 3.14
- Yarn 1

They come from `configs/mise.toml`, which Manjikaze copies to `~/.config/mise/conf.d/manjikaze.toml`. That file also makes mise follow the `.nvmrc` or `.node-version` of a project. pipx comes from the Arch package `python-pipx` and runs on the system's Python.

### Updates stay within the version

Each update installs the newest release within these versions, such as the newest Node.js 24, once that release is a day old. mise keeps the previous release next to it, so what you installed into that release still works. `mise prune` removes the releases that no configuration uses.

Manjikaze moves to the next major of Node.js or Python in a release of its own: change the version in `configs/mise.toml` in a pull request. Workstations get it with their first update after Manjikaze itself has updated.

### Set your own versions

Manjikaze overwrites `manjikaze.toml` with every update, so don't edit it. Set your own versions in `~/.config/mise/config.toml`, which goes before Manjikaze's:

```bash
mise use --global node@22
```

A project's `mise.toml`, `.nvmrc` or `.node-version` goes before both.

### Install command-line tools with mise

`npm install -g` and `pip install` put a package into one Node.js or Python release. The next release that an update installs doesn't have it. Install a command-line tool with mise or pipx instead, so it stays:

```bash
mise use --global npm:@biomejs/biome
pipx install httpie
```

### Yarn 2 and newer

A project that sets `"packageManager": "yarn@4.5.0"` in its `package.json` needs that Yarn. Yarn 1 stops in such a project and asks for Corepack, which Node.js no longer includes from version 25. Pin Yarn in the project's `mise.toml`:

```bash
mise use yarn@4
```

## Basic Usage

### Installing a Runtime

```bash
# Install the latest version
mise install python

# Install a specific version
mise install node@18.16.0

# Install latest in a major version
mise install node@18
```

### Project-specific Versions

```bash
# Create a mise.toml in your project directory
mise use node@18
mise use python@3.11
```

### Executing Commands

```bash
# Run a command with the configured runtime
mise exec -- npm install
mise exec -- python --version

# Short form
mise x -- npm install
```

### Listing Installed Versions

```bash
# Show all installed tools
mise ls

# Show available versions for a tool
mise ls-remote node
```

## Configuration Files

mise reads these files, each one going before the ones above it:

1. `~/.config/mise/conf.d/manjikaze.toml` has Manjikaze's defaults.
2. `~/.config/mise/config.toml` has your own versions and settings for every shell.
3. A project's `mise.toml` has the project's versions, and so do `.nvmrc` and `.node-version` for Node.js.

Example `mise.toml`:

```toml
[tools]
node = "18"
python = "3.11"

[env]
NODE_ENV = "development"
```

## Learn More

For complete documentation, visit:

- [Mise Official Documentation](https://mise.jdx.dev/)
- [GitHub Repository](https://github.com/jdx/mise)
