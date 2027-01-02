# The Sandbox

What the agent can do on your Mac, what stops it, and why.

An LLM can be misled, for example by a page it reads, and OpenCode's own permissions are no protection by themselves. So macOS holds it: each command runs in macOS's sandbox, set by Anthropic's sandbox-runtime from [sandbox.json](../opencode/sandbox.json).

## What It May Do

- **Files**: it changes only the project it is started in (the Git repo, or else the folder), and a folder of its own for chats and temporary files, which all projects share. It cannot read the rest of the home folder apart from a few tools, nor files that hold secrets, such as `.env` files, private keys and anything in a folder named `.secrets`. A secret in a file with an ordinary name it can read, so keep none in a project.
- **What it does not open**: the home folder itself, and without Git also not all of Documents, Desktop, Downloads and the like at once, since nothing could undo a mistake there. Nor `Library`, `Applications` and hidden folders, since files there can run by themselves, outside the sandbox.
- **Network**: its commands reach the lab, and the sites in the list, which code and packages come from.
- **The web**: it searches with `web_search` and reads a page with `web_read`. The lab opens only links that a search or a page has shown, so for a link of yours, tell the agent to search for the page.
- **Keys**: it cannot reach the program that holds your SSH keys, and gets no token from your shell, so it can neither push nor log in anywhere. It can read `~/.gitconfig`, so keep no token in that file.
- **Its own settings**: it can read them, not change them.
- **What it knows**: each chat starts with [what is refused](../opencode/refused.md), so it does not try it.
- **Reviews**: it can hand a finished change to a `reviewer`, a helper with a fresh start and without the tools that change files.

## In the Desktop App

The app holds many projects, so it cannot run in one sandbox. Each command gets a sandbox of its own, around the project it is for. The files that the app opens itself are checked by a [guard](../opencode/guard/index.js), a plugin of OpenCode.

- Reading a file, or a listing of a folder, outside the project asks you, one at a time, and a yes is for that one only. For a file it asks twice: first about its folder, then about the file itself. A no, since no question would be asked about it: a link that leads out, from inside or outside the project; a read elsewhere in the project's own Git repo, which the app counts as inside; and a read in the home's hidden files and folders or its Library, which hold keys and settings. It never asks to change anything outside the project, and it never asks about a file that holds a secret. In the terminal, a read outside the project is a no at once.
- If the app starts to ask before each action, its guard did not load, most likely after an update of the app. Install again, which says whether the app has another version than the tested one, then quit and open the app.
- It asks before it loads a skill, since a skill's file can be a link to anywhere. Say yes only to a skill you know.
- A command cannot change an `AGENTS.md` or a `CLAUDE.md`, since the app would read a link wherever it leads. The agent changes them with its edit tool.
- OpenCode's automations are off, since their commands do not run in the sandbox.
- Installing again puts the app's settings back. Where you changed them, yours are kept beside them, with the date in the name.

## What It Does Not Stop

- A site in the list could be sent what is in the project.
- What the agent writes runs without the sandbox once you run it. Read it first.
- Programs on your Mac that listen on `localhost` can be reached, since OpenCode's own parts talk that way.
- In the app, a flaw in OpenCode could get past the guard, and a project's own OpenCode settings can switch it off.
- The app updates itself, so it can be newer than the version the guard was tested with.

## The Picture

`setup` makes the icon and the pictures from [lou-coder.png](../assets/lou-coder.png). The app sets its icon again at each start, since an update brings its own back. A terminal that cannot show pictures, such as macOS's own, draws it in blocks.
