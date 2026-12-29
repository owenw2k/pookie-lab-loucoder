# LouCoder

A coding agent on your Mac that uses an LLM in someone's home lab instead of a company's: [OpenCode](https://opencode.ai) in a sandbox, already set up. It works in the terminal, in OpenCode's desktop app and in Zed.

## Install It

You need a Mac, and someone who shares their lab with you. They send you two links from Tailscale, the private network that connects you to it.

1. Open the app Terminal, paste this line and press Enter:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/owenw2k/pookie-lab-loucoder/main/install | bash
   ```

2. Type your Mac's password if it asks, and press Return. Nothing shows while you type; that is normal. When it says to press Return to go on, do that too.
3. Tailscale opens. macOS asks to allow its network extension and its VPN; allow both. The first is in System Settings, General, Login Items & Extensions, Network Extensions.
4. Sign in to Tailscale (an account is free), then open both links you were sent and accept them.
5. Back in Terminal, press Return. When it asks about the desktop app, type `y` and press Return.
6. Open the app OpenCode. It asks *Enable plugin "LouCoder Look"?*; press Enable.

The same line brings LouCoder up to date. Run it again too when it stops working after Homebrew updated Node.

## Use It

LouCoder works in a project: a folder that Git keeps track of. To make a new one, in Terminal:

```bash
mkdir ~/my-project
cd ~/my-project
git init
```

- **The app**: open that folder in OpenCode, and ask for something.
- **The terminal**: go to the folder with `cd`, then run `opencode`. For one task: `opencode run "make a web page with a clock"`.
- **Zed**: pick OpenCode in the Agent Panel. If the installer says to add it by hand, put this in Zed's settings:

  ```json
  "agent_servers": {
    "OpenCode": { "type": "custom", "command": "opencode", "args": ["acp"] }
  }
  ```

Good to know:

- The LLM does one thing at a time, so you can wait for someone else's task.
- It changes only the project you open. Read what it changed before you run it. [The Sandbox](docs/sandbox.md) says what it can and cannot do.
- What you ask goes to the lab, and its web searches go out through the lab's internet and are in its log. Whoever runs the lab could see both.
- Open only projects you trust: a project's own `opencode.json` can switch the limits off in the app.

## Take It Out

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

Fork this repo and change [lab.json](lab.json): the names people see, and the machine and port of each part. You need:

- a server that speaks the OpenAI API, serves a model called `code`, and says how much text it holds in `meta.n_ctx`, as llama.cpp does
- an MCP server at `/mcp` with the tools `search` and `read`, that answers at `/health`
- both on Tailscale

Then change the address of the repo in [install](install) and here.

## License

The code is under the [MIT license](LICENSE). The drawing of Lou in `assets/` is not: all rights to it are reserved, so put a picture of your own there in a fork.
