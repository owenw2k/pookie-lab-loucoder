# What Else There Is

Using Zed, uninstalling, and running LouCoder on your own lab.

## Use It in Zed

Pick OpenCode in Zed's Agent Panel. If the installer says to add it by hand, put this in Zed's settings:

```json
"agent_servers": {
  "OpenCode": { "type": "custom", "command": "opencode", "args": ["acp"] }
}
```

## Give It One Task

In a project, `opencode run "fix the typo in README.md"` does one task and ends.

## Uninstall

```bash
rm -rf ~/.local/share/loucoder ~/.local/bin/opencode
```

This removes the terminal's chats too. If you have the desktop app:

```bash
brew uninstall --cask opencode-desktop
rm -rf ~/.config/opencode/opencode.json ~/Library/"Application Support"/rune-opencode/plugins/loucoder-look
```

In Zed's settings, remove the `OpenCode` lines. The other programs it installed (Homebrew, Git, jq, Node, uv and Tailscale) stay, since you may use them for something else.

## Use It with Your Own Lab

Fork this repo and change [lab.json](../lab.json): the names people see, and the machine and port of each part. You need:

- a server that speaks the OpenAI API, serves a model called `code`, and says how much text it holds in `meta.n_ctx`, as llama.cpp does
- an MCP server at `/mcp` with the tools `search` and `read`, that answers at `/health`
- both on Tailscale

Then change the address of the repo in [install](../install) and in the README, and put a picture of your own in `assets/`.
