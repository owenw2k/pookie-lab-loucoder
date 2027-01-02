# What Is Refused

You work in a sandbox. What this list names fails every time, so do not try it, and do not run a command only to test the sandbox. Do the rest of the task, then tell the user which part is left for them.

- Reading the home folder (`~`) outside this project, apart from a few tools; in the desktop app the user is asked for each file, and a yes is for that file only
- In the desktop app a read or a listing outside the project is a no, not a question, when no question would be asked about it: elsewhere in the project's own Git repo, through a link, or in the home's hidden files and folders and its Library
- Reading files that hold secrets, also inside this project: `.env`, `.env.*`, `*.tfstate`, `*.tfstate.*`, `*.pem`, `*.key`, `*.p12`, `*.pfx`, `id_rsa`, `id_ecdsa`, `id_ed25519` and any folder named `.secrets`; example files for .env and the certificates that come with packages are open
- Changing anything outside this project; commands can keep temporary files in `$TMPDIR`
- Changing what other programs run or trust, also inside this project: `.opencode`, `opencode.json`, `opencode.jsonc`, `.claude`, `.zed`, `.vscode`, `.idea`, `.mcp.json`, `.gitmodules`, git's own settings and shell startup files
- `git push`, `gh`, and anything else that needs a key or a token of the user
- Reaching sites from a command, other than a few that code and packages come from; for anything else on the web, use the web search tool, then the web read tool on a link it gives
