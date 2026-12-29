<p align="center">
  <img src="assets/lou-coder.png" alt="Lou, a tabby cat in taped glasses" width="220">
</p>

<h1 align="center">LouCoder</h1>

LouCoder is a coding agent that runs on a self-hosted LLM in PookieLab. You ask for something, and he reads your project, looks things up on the web, and makes the change.

You talk to him in [OpenCode](https://opencode.ai), as an app or in the terminal. On your Mac he runs in a sandbox: he can change the project you open, and not the rest of your files.

## Install

You need a Mac and the two Tailscale links that PookieLab's owner sent you.

1. Open **Terminal**, paste this and press Return:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/owenw2k/pookie-lab-loucoder/main/install | bash
   ```

2. Type your Mac's password when it asks, and press Return. Nothing shows while you type. If it asks you to press Return to continue, do that too.
3. **Tailscale** opens. It is the private connection to PookieLab. Allow what macOS asks for: its network extension (in System Settings, General, Login Items & Extensions, Network Extensions) and its VPN.
4. Sign in to Tailscale (free), then open both links and accept them.
5. Go back to Terminal and press Return. When it asks about the desktop app, type `y` and press Return.
6. Open **OpenCode**. When it asks *Enable plugin "LouCoder Look"?*, press Enable.

To update LouCoder, or if he stops working, paste the same line again.

## Use

LouCoder works in one folder at a time. Make a folder for your project, then open it in the OpenCode app, or go to it in Terminal and type `opencode`. It can be a folder inside Documents, Desktop or Downloads, but not all of one of those.

Some things to try:

- *Make a web page with a clock.*
- *Explain what this project does.*
- *Look up how to add dark mode, then add it.*

## Good to Know

- **Undo needs Git.** Run `git init` in a project's folder first, and `/undo` can take back his last change. Without it, a file he overwrites is gone.
- **He does one thing at a time.** If someone else is using him, you wait your turn.
- **Read his changes before you run them.** He makes mistakes, and what you run yourself is not in the sandbox.
- **What you ask is not private from PookieLab.** Your questions go to its server. His web searches go out through its internet connection and are in its log.
- **Open only projects you trust.** A project's own `opencode.json` can switch off some of the limits in the app.

## More

- [The Sandbox](docs/sandbox.md): what he can and cannot reach.
- [What Else There Is](docs/more.md): using Zed, uninstalling, and running LouCoder on your own lab.

## License

The code is under the [MIT license](LICENSE). The drawing of Lou is not: all rights to it are reserved.
