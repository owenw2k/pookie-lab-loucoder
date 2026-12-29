// Keeps the agent in OpenCode's desktop app to the project it is in (docs/sandbox.md).
// The app has no sandbox around it, so each command gets one of its own, and
// each file the app opens itself is checked here. The app's settings ask the
// user about everything; this gives the yes, so without it the app asks.
import fs from "node:fs"
import os from "node:os"
import path from "node:path"
import { fileURLToPath } from "node:url"

const shell = path.join(path.dirname(fileURLToPath(import.meta.url)), "..", "boxed-shell")
// web_search and web_read are the lab's own, which open only links they have
// shown, unless a project's own settings put another server in their place.
const allowed = ["read", "edit", "shell", "glob", "question", "subagent", "web_search", "web_read"]
// What sandbox.json closes inside a project: what other programs run or trust,
// and secrets. In lower case, since macOS takes .GIT for .git.
const closed =
  /(^|\/)(\.git|\.gitmodules|\.opencode|\.zed|\.vscode|\.idea|\.claude|\.mcp\.json|opencode\.jsonc?|\.secrets|\.env(?!\.example$)(\..*)?|[^/]*\.tfstate(\..*)?|[^/]*\.(pem|key|p12|pfx)|id_(rsa|ecdsa|ed25519))(\/|$)/

// Keys that are public: the web's certificates, and what comes with a package.
const known = /((^|\/)(cacert|roots)\.pem|(^|\/)(node_modules|site-packages)\/.*\.(pem|key))$/

// Where a path leads once its links are followed, also for a file not made yet.
function real(file) {
  try {
    return fs.realpathSync.native(file)
  } catch {
    if (fs.lstatSync(file, { throwIfNoEntry: false })) throw new Error(`${file} cannot be followed`)
    return path.join(real(path.dirname(file)), path.basename(file))
  }
}
const holds = (folder, file) => !path.relative(folder, file).split(path.sep).includes("..")

// Whether a folder is too much to open: what holds the home folder, and without
// Git, which could undo a mistake, what boxed refuses too. Files in some of those
// places run by themselves, outside the sandbox.
const tracked = (folder) =>
  fs.existsSync(path.join(folder, ".git")) || (folder !== path.dirname(folder) && tracked(path.dirname(folder)))
function tooMuch(root) {
  const home = real(os.homedir())
  if (holds(root, home)) return true
  if (tracked(root)) return false
  const place = path.relative(home, root).toLowerCase()
  return !holds(home, root) || /^(\.|(library|applications)(\/|$)|(desktop|documents|downloads|movies|music|pictures|public)$)/.test(place)
}

export function check(project, given) {
  const root = real(project)
  if (tooMuch(root)) throw new Error(`${root} is too much to open; make a folder for your project and open that`)
  const file = real(path.resolve(root, given.replace(/^~(?=\/|$)/, os.homedir())))
  if (!holds(root, file)) throw new Error(`${given} is outside the project`)
  const name = path.relative(root, file).toLowerCase()
  if (closed.test(name) && !(known.test(name) && !closed.test(path.dirname(name)))) throw new Error(`${given} is closed to the agent`)
}

export default {
  id: "lab-guard",
  setup: async (ctx) => {
    await ctx.tool.hook("execute.before", (call) => {
      for (const given of [".", call.input?.path, call.input?.workdir, call.input?.directory])
        if (typeof given === "string") check(ctx.location.directory, given)
    })
    await ctx.shell.hook("create.before", (call) => {
      call.shell = shell
    })
    await ctx.permission.hook("evaluate", (asked) => {
      if (asked.effect === "ask" && allowed.includes(asked.action)) asked.effect = "allow"
    })
  },
}
