# Working in This Repo

This repo is public, and people run it on their own Macs with one line. `main` is what they get.

## Rules

- No secrets, no personal details, and no address or network name of a lab. `lab.json` holds the names of machines and ports only; `setup` asks Tailscale for the addresses.
- Everything runs in macOS's bash 3.2, and is safe to run twice.
- A script that cannot do its job stops, and says what failed and what to do next. `setup` checks what it needs before it changes anything.
- Keep it small. Use a tool that is already here before you add one, and pin what you add.
- Each behavior has a test that can fail, in `tests/`.
- Comments say why, in plain words. Say "LLM".

## When a Change Touches the Sandbox

`opencode/sandbox.json`, `opencode/boxed`, `opencode/guard/`, the permissions in `opencode/settings.json` and `opencode/desktop-permissions.json` say what an agent can do on someone's Mac. `install` and `setup` run outside the sandbox. So for a change to any of these:

1. Say in the pull request what it opens and what it closes, in plain words.
2. Keep the sandbox, the guard, `opencode/refused.md` and [docs/sandbox.md](docs/sandbox.md) the same: each thing that is closed is closed in all of them.
3. Give the change to a fresh model that has not seen the work, and ask it for ways out of the sandbox. Fix or answer what it finds, and say so in the pull request.

## Where Things Are

- `install`: what the pasted line runs. It gets the programs and this repo, then runs `setup`.
- `setup`: fills in the settings and installs them in `~/.local/share/loucoder`.
- `lab.json`: the lab it connects to.
- `opencode/`: OpenCode's settings, its sandbox and its guard.
- `pictures/`: makes the icon and the pictures, and the plugins that show them.

## Before You Finish

```bash
brew install bats-core gitleaks pre-commit
gitleaks dir .
pre-commit run --all-files
bats tests
```

An agent commits on a branch and never pushes; the owner does.
