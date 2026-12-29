<p align="center">
  <img src="assets/lou-coder.png" alt="Lou, a tabby cat in taped glasses" width="220">
</p>

<h1 align="center">LouCoder</h1>

<p align="center">Lou is a cat. He also writes code.</p>

LouCoder is a coding agent that lives in PookieLab, a home lab named after the other cat. You ask for something, he reads your project, looks things up on the web, and makes the change. There is no company in the middle: he thinks on a computer in someone's home, and you reach him over a private link.

You talk to him in [OpenCode](https://opencode.ai), as an app or in the terminal. On your Mac he is kept in a sandbox, like any cat near a keyboard: he can touch the project you open, and not the rest of your files.

## Let Him In

He comes by invitation. You need a Mac and the two links that PookieLab's owner sent you.

1. Open **Terminal**, paste this and press Return:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/owenw2k/pookie-lab-loucoder/main/install | bash
   ```

2. Type your Mac's password when it asks. Nothing shows while you type; keep going and press Return. Press it again whenever it says so.
3. **Tailscale** opens. It is the private link to Lou. Allow what macOS asks for; the first switch is in System Settings, General, Login Items & Extensions, Network Extensions.
4. Sign in to Tailscale (free), then open both of your links and accept them.
5. Go back to Terminal and press Return. Say `y` to the desktop app.
6. Open **OpenCode**. It asks *Enable plugin "LouCoder Look"?* Press Enable, and there he is.

Paste the same line again to update him, or if he stops waking up.

## Ask Him for Something

Lou works in one folder at a time. Make one for your project, and open it in the OpenCode app; or go there in Terminal and type `opencode`. He does not open all of Documents, Desktop or Downloads at once, but a folder in them is fine. Then try:

- *Make a web page with a clock that ticks.*
- *What does this project do? Explain it like I just got here.*
- *Look up how to add dark mode, then add it.*

## House Rules

- **Git is his undo button.** In a folder where you once ran `git init`, `/undo` takes back his last change. Anywhere else, what he overwrites is gone.
- **He does one thing at a time.** If he is slow to look up, someone else is petting him.
- **Read his work before you run it.** He is good, and he is a cat. The sandbox holds him, not you.
- **PookieLab can see what you ask.** Your questions go to the lab, and his web searches go out from its home internet and are in its log.
- **Open only projects you trust.** A project's own `opencode.json` can loosen the rules in the app.

[The Sandbox](docs/sandbox.md) says exactly what he can and cannot reach. [What Else There Is](docs/more.md) has Zed, how to take LouCoder out again, and how to run one on a lab of your own.

## License

The code is [MIT](LICENSE). Lou is not: all rights to his drawing are reserved.
