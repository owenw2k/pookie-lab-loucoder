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

// What is closed is tested on the name under the project, or on the whole path
// once a link leads out of it, so a secret stays closed either way.
const isClosed = (name) => closed.test(name) && !(known.test(name) && !closed.test(path.dirname(name)))

export function check(project, given, ask) {
  const root = real(project)
  if (tooMuch(root)) throw new Error(`${root} is too much to open; make a folder for your project and open that`)
  const where = path.resolve(root, given.replace(/^~(?=\/|$)/, os.homedir()))
  const file = real(where)
  const outside = !holds(root, file)
  // What is closed is tested on the name under the project, or on the whole path
  // once it leads out of it, so a secret stays closed either way.
  if (isClosed((outside ? file : path.relative(root, file)).toLowerCase()))
    throw new Error(`${given} is closed to the agent`)
  // A path outside by its name is a question to the owner, for a read or a
  // listing, since the app asks about it and a yes is for that one only. A link
  // inside the project leads out without that question, so it is a no.
  if (outside && (holds(root, where) || !ask)) throw new Error(`${given} is outside the project`)
}

export default {
  id: "lab-guard",
  setup: async (ctx) => {
    await ctx.tool.hook("execute.before", (call) => {
      // A read of a file, or a listing of a folder, outside the project is a
      // question to the owner, one at a time; a yes is for that one only. The
      // other tools change or run things, where a yes would hold for the next
      // one too, so they stay a no. What is closed is a no either way.
      const ask = call.tool === "read" || call.tool === "glob"
      const given = [".", call.input?.path, call.input?.workdir, call.input?.directory]
      // A patch says its paths in its text, not in a field, so the text is
      // read wherever it comes, and it is never a question.
      if (typeof call.input?.patchText === "string")
        for (const line of String(call.input?.patchText ?? "").split("\n").map((line) => line.trim()))
          for (const mark of ["*** Add File: ", "*** Delete File: ", "*** Update File: ", "*** Move to: "])
            if (line.startsWith(mark)) given.push(line.slice(mark.length).trim())
      for (const one of given) if (typeof one === "string") check(ctx.location.directory, one, ask)
    })
    await ctx.shell.hook("create.before", (call) => {
      call.shell = shell
    })
    await ctx.permission.hook("evaluate", (asked) => {
      if (asked.effect === "ask" && allowed.includes(asked.action)) asked.effect = "allow"
    })
  },
}
