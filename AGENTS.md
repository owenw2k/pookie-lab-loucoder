# Working in This Repo

This repo is public, and people run it on their own Macs with one line. `main` is what they get.

## Rules

- No secrets, no personal details, and no address or network name of a lab. `lab.json` holds the names of machines and ports only; `setup` asks Tailscale for the addresses.
- Everything runs in macOS's bash 3.2, and is safe to run twice.
- A script that cannot do its job stops, and says what failed and what to do next. `setup` checks what it needs before it changes anything.
- Keep it small. Use a tool that is already here before you add one, and pin what you add.
- A change to `opencode/sandbox.json` or `opencode/guard/` changes what an agent can do on someone's Mac. The two must agree, and so must `opencode/refused.md`. Say in the pull request what opens or closes.
- Each behavior has a test that can fail, in `tests/`.
- Comments say why, in plain words. Say "LLM".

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
