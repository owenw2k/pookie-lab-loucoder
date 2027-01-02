#!/usr/bin/env bats
# Tests for setup and for what it installs from opencode/: the pinned versions with
# what the lab says filled in, and OpenCode in any project, in its sandbox. Fakes
# stand in for npm, node, uv, curl and srt.
load lib

# The folder and what it reads, with a home folder that has nothing in it.
opencode_home() {
  WORK="$(cd "$(mktemp -d)" && pwd -P)"
  FAKEBIN="$WORK/fake"
  mkdir -p "$WORK/repo" "$WORK/home/app/src" "$FAKEBIN"
  cp -R "$REPO_ROOT/setup" "$REPO_ROOT/opencode" "$REPO_ROOT/pictures" "$WORK/repo/"
  echo '{"name": "Demo Lab", "model": "Lou Coder", "llm": {"machine": "demo-llm", "port": 8001}, "web": {"machine": "demo-web", "port": 8000}}' > "$WORK/repo/lab.json"
  git init -q "$WORK/home/app"
  cat > "$FAKEBIN/npm" <<FAKE
#!/usr/bin/env bash
[ -z "\${NPM_DOWN:-}" ] || exit 1
[ -f "\$3/package-lock.json" ] || exit 1
mkdir -p "\$3/node_modules/.bin"
cat > "\$3/node_modules/.bin/srt" <<'SRT'
#!/usr/bin/env bash
echo "\$3 \$(basename "\$4") \${*:5}" > "$FAKEBIN/args"
echo "\$2" > "$FAKEBIN/settings"
echo "\$PWD \$CLAUDECODE \${SECRET_TOKEN:-no token} \$XDG_CONFIG_HOME" > "$FAKEBIN/started"
SRT
chmod +x "\$3/node_modules/.bin/srt"
FAKE
  cat > "$FAKEBIN/uv" <<FAKE
#!/usr/bin/env bash
[ -z "\${UV_DOWN:-}" ] || exit 1
echo "\$*" > "$FAKEBIN/made" && echo "\${*: -1}" > "\${*: -2:1}/picture.json"
FAKE
  printf '#!/bin/sh\necho "$*" >> "%s/icon"\nexit ${ICON_REFUSED:-0}\n' "$FAKEBIN" > "$FAKEBIN/osascript"
  printf '#!/bin/sh\necho "${OS_NAME:-Darwin}"\n' > "$FAKEBIN/uname"
  cat > "$FAKEBIN/node" <<'FAKE'
#!/bin/sh
case "$2" in *versions*) [ -z "${OLD_NODE:-}" ]; exit ;; esac
[ "$1" = -e ] || exec "$@"
case "$2" in *execPath*) echo "$0"; exit ;; esac
exit 1
FAKE
  # On another network than one's own a machine has a full name only, and other
  # machines can start with the same letters.
  cat > "$FAKEBIN/tailscale" <<FAKE
#!/bin/sh
echo look >> "$FAKEBIN/looks"
[ "\$(grep -c . "$FAKEBIN/looks")" -ge "\${ACCEPTED_AT:-0}" ] || { echo '{"BackendState": "NeedsLogin", "Peer": null}'; exit; }
echo '{"Peer": {"a": {"DNSName": "demo-llm2.demo.ts.net.", "TailscaleIPs": ["100.64.0.9"]}, "b": {"DNSName": "demo-llm.demo.ts.net.", "TailscaleIPs": ["fd7a:115c:a1e0::5", "100.64.0.5"]}, "c": {"DNSName": "demo-web.demo.ts.net.", "TailscaleIPs": ["100.64.0.6"]}}}' \\
  | jq --arg only "\${ONLY:-demo-}" '.Peer |= with_entries(select(.value.DNSName | startswith(\$only)))'
FAKE
  cat > "$FAKEBIN/brew" <<FAKE
#!/bin/sh
[ "\$1" != list ] || exec test -e "$FAKEBIN/desktop"
[ -z "\${BREW_DOWN:-}" ] && echo "\$*" >> "$FAKEBIN/desktop" && mkdir -p "$WORK/apps/OpenCode.app"
FAKE
  printf '#!/bin/sh\n[ "$4" != http://100.64.0.6:8000/health ] || exit ${WEB_OFF:-0}\n[ -z "${LLM_OFF:-}" ] || exit 7\n[ "$4" = http://100.64.0.5:8001/v1/models ] && echo "{\\"data\\": [{\\"meta\\": {\\"n_ctx\\": ${LLM_SIZE:-9000}}}]}"\n' > "$FAKEBIN/curl"
  printf '#!/bin/sh\n[ -d "${2%%/Contents/Info}" ] && echo "${APP_VERSION:-%s}"\n' "$(jq -r '.dependencies["@opencode/cli"]' "$REPO_ROOT/opencode/package.json")" > "$FAKEBIN/defaults"
  chmod +x "$FAKEBIN/"*
  exec < /dev/null
  # An OpenCode that is really on this computer must not be seen here.
  rest="$(tr ':' '\n' <<< "$PATH" | while read -r dir; do [ -e "$dir/opencode" ] || printf ':%s' "$dir"; done)"
  export HOME="$WORK/home" PATH="$WORK/home/.local/bin:$FAKEBIN$rest"
  export APPLICATIONS="$WORK/apps"
  APP="$HOME/.local/share/loucoder/app"
  SETUP="$WORK/repo/setup"
}

t_any_project() {
  opencode_home
  "$SETUP" >/dev/null && cd "$HOME/app/src" && SECRET_TOKEN=x opencode run "say hi" || return 1
  [ "$(cat "$FAKEBIN/args")" = "-- opencode run say hi --standalone" ] || { cat "$FAKEBIN/args"; return 1; }
  [ "$(cat "$FAKEBIN/started")" = "$HOME/app 1 no token $APP/config" ] && [ -d "$APP/config/opencode" ] || { cat "$FAKEBIN/started"; return 1; }
}
t_editor() {
  opencode_home
  "$SETUP" >/dev/null && cd "$HOME/app" && opencode acp && [ "$(cat "$FAKEBIN/args")" = "-- opencode acp" ] || { cat "$FAKEBIN/args"; return 1; }
}
t_editor_no_project() {
  opencode_home
  "$SETUP" >/dev/null && cd "$HOME" && fails_with "make a folder for your project" opencode acp && [ ! -e "$FAKEBIN/args" ]
}
t_zed_settings() {
  opencode_home
  zed="$HOME/.config/zed/settings.json"
  mkdir -p "$HOME/.config/zed"
  printf '// Mine\n{\n  // A size\n  "font": { "size": 14 },\n  "vim": true\n}\n' > "$zed" && cp "$zed" "$WORK/mine"
  "$SETUP" >/dev/null && "$SETUP" >/dev/null || return 1
  [ "$(grep -v agent_servers "$zed")" = "$(cat "$WORK/mine")" ] || { cat "$zed"; return 1; }
  grep -v '^ *//' "$zed" | jq -e '.vim and .agent_servers.OpenCode.command == "opencode" and .agent_servers.OpenCode.args == ["acp"]' >/dev/null
}
t_no_zed() {
  opencode_home
  out="$("$SETUP")" && grep -q "is set up" <<< "$out" && ! grep -q Zed <<< "$out" && [ ! -e "$HOME/.config/zed" ]
}
t_zed_by_hand() {
  opencode_home
  zed="$HOME/.config/zed/settings.json"
  mkdir -p "$HOME/.config/zed"
  "$SETUP" | grep "by hand" >/dev/null || return 1
  for mine in '{ "vim": true }' "$(printf '{\n  "agent_servers": {}\n}')"; do
    echo "$mine" > "$zed"
    "$SETUP" | grep "by hand" >/dev/null && [ "$(cat "$zed")" = "$mine" ] || return 1
  done
}
t_desktop() {
  opencode_home
  usual="$HOME/.config/opencode/opencode.json"
  "$SETUP" <<< y >/dev/null && [ "$(cat "$FAKEBIN/desktop")" = "install --cask opencode-desktop" ] || return 1
  jq -e --arg guard "$APP/guard" '.plugins[-1] == $guard and .automations == false and .permissions[0] == {action: "*", resource: "*", effect: "ask"} and (.permissions | index({action: "shell", resource: "git push *", effect: "deny"}))' "$usual" >/dev/null || return 1
  [ "$(jq -r .providers.lab.settings.baseURL "$usual")" = "http://100.64.0.5:8001/v1" ] || return 1
  # A second run asks nothing, installs nothing and keeps nothing, also when what
  # setup itself writes has changed since.
  out="$(LLM_SIZE=7000 "$SETUP")" && ! grep -q "Want the desktop app" <<< "$out" && [ "$(grep -c . "$FAKEBIN/desktop")" = 1 ] && [ "$(ls "$HOME/.config/opencode")" = opencode.json ]
}
t_desktop_deleted() {
  opencode_home
  "$SETUP" <<< y >/dev/null && rm -r "$APPLICATIONS/OpenCode.app" && "$SETUP" >/dev/null || return 1
  [ -d "$APPLICATIONS/OpenCode.app" ] && [ "$(tail -1 "$FAKEBIN/desktop")" = "reinstall --cask opencode-desktop" ]
}
# A read outside the project is a no at once in the terminal, and in the app a
# question the owner answers once, with no yes saved for the next one.
t_outside_read() {
  opencode_home
  "$SETUP" <<< y >/dev/null || return 1
  jq -e '(.permissions | index({action: "external_directory", resource: "*", effect: "deny"})) != null
    and (.policies | index({action: "experimental.permission.save", resource: "external_directory:*", effect: "deny"})) != null
    and (.policies | index({action: "experimental.permission.save", resource: "read:/*", effect: "deny"})) != null' "$APP/opencode.json" >/dev/null || return 1
  jq -e '(.permissions | index({action: "external_directory", resource: "*", effect: "ask"})) != null
    and (.permissions | index({action: "external_directory", resource: "*", effect: "deny"})) == null' "$HOME/.config/opencode/opencode.json"
}
t_version_same() {
  opencode_home
  out="$("$SETUP" <<< y)" && ! grep -q "was tested with" <<< "$out"
}
t_version_other() {
  opencode_home
  APP_VERSION=99.1 "$SETUP" <<< y | grep "The desktop app is version 99.1 and its guard was tested with" >/dev/null
}
t_desktop_already() {
  opencode_home
  mkdir -p "$APPLICATIONS/OpenCode.app" "$HOME/.config/opencode" && echo mine > "$HOME/.config/opencode/opencode.json"
  "$SETUP" | grep "is here already" >/dev/null && [ "$(cat "$HOME/.config/opencode/opencode.json")" = mine ] || return 1
  "$SETUP" <<< y | grep "quit it and open it again" >/dev/null && [ ! -e "$FAKEBIN/desktop" ] && jq -e .permissions "$HOME/.config/opencode/opencode.json" >/dev/null || return 1
  [ "$(cat "$HOME/.config/opencode/opencode.json."*)" = mine ]
}
t_ready() {
  opencode_home
  "$SETUP" >/dev/null && "$SETUP" >/dev/null && [ "$(command -v opencode)" = "$HOME/.local/bin/opencode" ]
}
t_not_ready() {
  opencode_home
  fails_with "on a Mac only" env OS_NAME=Linux "$SETUP" && fails_with "Node 22.12 or newer" env OLD_NODE=1 "$SETUP" || return 1
  cp "$FAKEBIN/uname" "$FAKEBIN/opencode"
  fails_with "another OpenCode is at $FAKEBIN/opencode" "$SETUP" && [ ! -e "$HOME/.local" ]
}
t_no_desktop() {
  opencode_home
  for answer in n "" other; do
    "$SETUP" <<< "$answer" >/dev/null && [ ! -e "$FAKEBIN/desktop" ] && [ ! -e "$HOME/.config/opencode" ] || return 1
  done
}
t_desktop_fails() {
  opencode_home
  mkdir -p "$HOME/.config/opencode" && echo '{}' > "$HOME/.config/opencode/opencode.jsonc"
  fails_with "would win over the settings here" "$SETUP" <<< y && [ ! -e "$HOME/.config/opencode/opencode.json" ] && [ ! -e "$FAKEBIN/desktop" ] || return 1
  rm "$HOME/.config/opencode/opencode.jsonc"
  fails_with "could not install the desktop app" env BREW_DOWN=1 "$SETUP" <<< y
}
# The plugins that show the pictures, each with what make.py made for it.
t_pictures() {
  opencode_home
  in_app="$HOME/Library/Application Support/rune-opencode/plugins/loucoder-look"
  "$SETUP" <<< n >/dev/null && [ ! -e "$HOME/Library" ] || return 1
  [ "$(cat "$FAKEBIN/made")" = "run --quiet --no-project --isolated --no-config --python 3.13 --with-requirements pictures/requirements.txt pictures/make.py assets/lou-coder.png $APP/pictures $APPLICATIONS/OpenCode.app" ] || return 1
  [ "$(ls "$APP/config/opencode/plugins/loucoder-look" | paste -sd ' ' -)" = "package.json picture.json tui.tsx" ] || return 1
  "$SETUP" <<< y >/dev/null && touch "$in_app/old.js" && "$SETUP" >/dev/null || return 1
  [ "$(cat "$in_app/picture.json")" = "$APPLICATIONS/OpenCode.app" ] && [ "$(ls "$in_app" | paste -sd ' ' -)" = "app.js init.js picture.json plugin.toml" ] || return 1
  grep -qx 'app = "app.js"' "$in_app/plugin.toml" && grep -qx 'capabilities = \["process"\]' "$in_app/plugin.toml"
}
t_icon() {
  opencode_home
  "$SETUP" <<< n >/dev/null && [ ! -e "$FAKEBIN/icon" ] && "$SETUP" <<< y >/dev/null || return 1
  [ "$(cat "$FAKEBIN/icon")" = "-l JavaScript $APP/pictures/set-icon.js $APP/pictures/icon.png $APPLICATIONS/OpenCode.app" ] && [ -f "$APP/pictures/set-icon.js" ]
}
t_icon_refused() {
  opencode_home
  out="$(ICON_REFUSED=1 "$SETUP" <<< y)" && grep -q "did not let setup change the app's icon" <<< "$out" && grep -q "is set up" <<< "$out"
}
t_no_pictures() {
  opencode_home
  fails_with "could not make the pictures" env UV_DOWN=1 "$SETUP" && [ ! -e "$HOME/.local/bin/opencode" ] || return 1
  # A plugin without its picture would show as broken in the OpenCode of an earlier run.
  [ ! -e "$APP/config/opencode/plugins" ] || return 1
  rm "$FAKEBIN/uv"
  PATH="$(tr ':' '\n' <<< "$PATH" | while read -r dir; do [ -e "$dir/uv" ] || printf '%s:' "$dir"; done)"
  rm -rf "$HOME/.local" && fails_with "uv is missing" "$SETUP" && [ ! -e "$HOME/.local" ]
}
# The shell the app gives its agent, called as the app calls it.
t_boxed_shell() {
  opencode_home
  "$SETUP" >/dev/null && cd "$HOME/app/src" && SECRET_TOKEN=x "$APP/boxed-shell" -c "ls" || return 1
  grep -q '^-- bash -c .* '"$HOME"'/app/src -c ls$' "$FAKEBIN/args" || { cat "$FAKEBIN/args"; return 1; }
  [ "$(cat "$FAKEBIN/started")" = "$HOME/app 1 no token $APP/config" ] || { cat "$FAKEBIN/started"; return 1; }
}
t_boxed_shell_refuses() {
  opencode_home
  "$SETUP" >/dev/null && cd "$HOME" && fails_with "make a folder for your project" "$APP/boxed-shell" -c "ls" && [ ! -e "$FAKEBIN/args" ]
}

# Loads the guard as the app does, in the project $PWD/app of a home folder with
# files and links to try, and prints what it does with the calls in the JSON $1.
guard() {
  node --input-type=module - "$REPO_ROOT/opencode/guard/index.js" "$1" <<'JS'
import fs from "node:fs"
const [, , file, calls] = process.argv
const hooks = {}
const domain = (name) => ({ hook: async (event, run) => { hooks[name + event] = run } })
await (await import(file)).default.setup({ location: { directory: process.env.PROJECT ?? "app" }, tool: domain("tool."), shell: domain("shell."), permission: domain("permission.") })
for (const call of JSON.parse(calls)) {
  try { await hooks[call.hook](call); console.log(call.shell ? "boxed " + fs.existsSync(call.shell) : call.effect ?? "ok") } catch (error) { console.log("no") }
}
JS
}
guard_home() {
  command -v node >/dev/null || { echo "this test needs Node"; return 1; }
  HOME="$(cd "$(mktemp -d)" && pwd -P)"; export HOME; cd "$HOME" || return 1
  mkdir -p app/src app/.git/hooks other
  touch app/src/a app/.env private other/secret
  ln -s "$HOME/other" app/src/out; ln -s "$HOME/private" app/src/one; ln -s ../.git/hooks app/src/hooks; ln -s "$HOME/nowhere" app/src/lost
}
# What the guard says about opening each path, a line each.
opened() { guard "$(printf '%s\n' "$@" | jq -Rnc '[inputs | {hook: "tool.execute.before", input: {path: .}}]')" | sort -u; }
# shellcheck disable=SC2088 # the guard expands it
t_guard_lets_work() {
  guard_home && [ "$(opened . "~/app/src/a" src/a src/new "src/deep/new" "$HOME/app/src/a" src/..a .gitignore .github/x)" = ok ] || return 1
  [ "$(guard '[{"hook":"shell.create.before","shell":"/bin/zsh"},{"hook":"permission.evaluate","action":"edit","effect":"ask"},{"hook":"permission.evaluate","action":"edit","effect":"deny"},{"hook":"permission.evaluate","action":"mcp","effect":"ask"}]' | paste -sd ' ' -)" = "boxed true allow deny ask" ]
}
# shellcheck disable=SC2088 # the guard expands it
t_guard_stops() {
  guard_home || return 1
  for path in .. "$HOME/private" ../other/secret .env .env.local .git/config .GIT/hooks/x .zed/settings.json .Zed/x .opencode/x opencode.json opencode.jsonc .claude/x .vscode/tasks.json .idea/x .mcp.json .gitmodules src/.opencode/x "~/private" "~/app/src/out/secret" infra/a.tfstate; do
    [ "$(opened "$path")" = no ] || { echo "$path is open"; return 1; }
  done
  [ "$(guard '[{"hook":"tool.execute.before","input":{"command":"ls","workdir":"../other"}}]')" = no ] && [ "$(guard '[{"hook":"tool.execute.before","input":{"directory":"../other"}}]')" = no ] && [ "$(PROJECT=. opened app/src/a)" = no ]
}
t_guard_links() {
  guard_home || return 1
  for path in src/out src/out/secret src/out/new src/one src/lost src/hooks/pre-commit; do
    [ "$(opened "$path")" = no ] || { echo "$path is open"; return 1; }
  done
}
# In the app, a read or a listing outside the project goes to the owner, one at
# a time; a secret goes to no one, and the other tools keep their no.
t_guard_asks() {
  guard_home || return 1
  touch other/.env other/key.pem
  [ "$(guard '[{"hook": "tool.execute.before", "input": {"path": "../other"}, "tool": "read"}, {"hook": "tool.execute.before", "input": {"path": "../other/secret"}, "tool": "read"}, {"hook": "tool.execute.before", "input": {"path": "~/other"}, "tool": "read"}, {"hook": "tool.execute.before", "input": {"path": "../other", "pattern": "*"}, "tool": "glob"}, {"hook": "tool.execute.before", "input": {"pattern": "**"}, "tool": "glob"}]' | paste -sd ' ' -)" = "ok ok ok ok ok" ] || return 1
  [ "$(guard '[{"hook": "tool.execute.before", "input": {"path": "../other/.env"}, "tool": "read"}, {"hook": "tool.execute.before", "input": {"path": "../other/key.pem"}, "tool": "read"}, {"hook": "tool.execute.before", "input": {"path": "../other"}, "tool": "edit"}, {"hook": "tool.execute.before", "input": {"path": "../other/x"}, "tool": "write"}, {"hook": "tool.execute.before", "input": {"workdir": "../other"}, "tool": "shell"}, {"hook": "tool.execute.before", "input": {"directory": "../other"}, "tool": "cd"}, {"hook": "tool.execute.before", "input": {"path": "../other"}}]' | paste -sd ' ' -)" = "no no no no no no no" ]
  [ "$(guard '[{"hook": "permission.evaluate", "action": "external_directory", "effect": "ask"}]')" = ask ]
}
# A link inside the project that leads out is a no for a read and a listing too:
# the app would not ask about it, and the file would come back all the same.
t_guard_link_asks() {
  guard_home || return 1
  [ "$(guard '[{"hook": "tool.execute.before", "input": {"path": "src/out"}, "tool": "read"}, {"hook": "tool.execute.before", "input": {"path": "src/one"}, "tool": "read"}, {"hook": "tool.execute.before", "input": {"path": "src/out", "pattern": "*"}, "tool": "glob"}, {"hook": "tool.execute.before", "input": {"path": "src/lost"}, "tool": "read"}, {"hook": "tool.execute.before", "input": {"path": "src/out/secret"}, "tool": "read"}]' | paste -sd ' ' -)" = "no no no no no" ]
}
# The project is a subfolder of its repo: the app counts the whole repo as inside
# and asks nothing about it, so a read elsewhere in the repo is a no.
t_guard_repo() {
  guard_home || return 1
  touch app/notes
  [ "$(PROJECT=app/src guard '[{"hook": "tool.execute.before", "input": {"path": "../notes"}, "tool": "read"}]')" = no ] || return 1
  # A .git made after the app opened the project does not hide the repo.
  mkdir app/src/.git
  [ "$(PROJECT=app/src guard '[{"hook": "tool.execute.before", "input": {"path": "../notes"}, "tool": "read"}]')" = no ]
}
# A link named outside the project: the question would name the link, not the file
# it leads to, so it is a no.
t_guard_link_outside() {
  guard_home || return 1
  ln -s "$HOME/other/secret" other/link
  [ "$(guard '[{"hook": "tool.execute.before", "input": {"path": "../other/link"}, "tool": "read"}]')" = no ]
}
# A hidden file or folder in the home, and anything under the home's Library, are
# a no without a question, since a question names a place, not the file in it.
t_guard_home_no() {
  guard_home || return 1
  touch "$HOME/.hidden"
  mkdir -p "$HOME/Library/Sub" && touch "$HOME/Library/Sub/thing"
  [ "$(guard '[{"hook": "tool.execute.before", "input": {"path": "../.hidden"}, "tool": "read"}, {"hook": "tool.execute.before", "input": {"path": "../Library/Sub/thing"}, "tool": "read"}]' | paste -sd ' ' -)" = "no no" ]
}
# A read named by its full path is left to the owner, so they see the exact file;
# the rest of what it knows it lets through. OpenCode gives the paths as a list.
t_guard_eval_read() {
  guard_home || return 1
  [ "$(guard '[{"hook":"permission.evaluate","action":"read","effect":"ask","resources":["/x/y"]},{"hook":"permission.evaluate","action":"read","effect":"ask","resources":["src/a"]},{"hook":"permission.evaluate","action":"edit","effect":"ask","resources":["/x/y"]}]' | paste -sd ' ' -)" = "ask allow allow" ]
}
# A patch says its paths in its text, and an outside one is a no, not a question.
t_guard_patch() {
  guard_home || return 1
  inside='*** Begin Patch
*** Add File: src/inside.txt
+one
*** End Patch'
  moved='*** Begin Patch
*** Update File: src/a
*** Move to: ../other/moved
*** End Patch'
  added='*** Add File: ../other/new.txt
+x
*** End Patch'
  [ "$(guard "$(jq -cn --arg inside "$inside" --arg moved "$moved" --arg added "$added" '[
    {hook: "tool.execute.before", tool: "patch", input: {patchText: $inside}},
    {hook: "tool.execute.before", tool: "patch", input: {patchText: $moved}},
    {hook: "tool.execute.before", tool: "patch", input: {patchText: $added}},
    {hook: "tool.execute.before", input: {patchText: $added}}
  ]')" | paste -sd ' ' -)" = "ok no no no" ]
}
# Files that hold secrets, each as the agent could name it in a project.
SECRETS=(.secrets/a.toml src/.secrets/a.toml infra/terraform.tfstate infra/terraform.tfstate.backup .env src/.env.local .env.production src/a.pem src/a.key src/a.p12 src/a.pfx src/id_rsa src/id_ecdsa src/id_ed25519)
# Prints the secrets that a command could read under the sandbox.json in $1.
readable() {
  local secret shut entry
  for secret in "${SECRETS[@]}"; do
    shut=""
    while IFS= read -r entry; do
      # shellcheck disable=SC2053 # the entry is a pattern
      case "$entry" in
        # A folder that is closed closes what is in it.
        "**/"*) [[ "/$secret/" == */${entry#"**/"}/* ]] && shut=1 ;;
        *) [[ "$secret" == "$entry"/* ]] && shut=1 ;;
      esac
    done < <(jq -r '.filesystem.denyRead[]' "$1")
    [ -n "$shut" ] || echo "$secret"
  done
}
t_secrets() {
  guard_home && [ "$(opened "${SECRETS[@]}")" = no ] || return 1
  [ -z "$(readable "$REPO_ROOT/opencode/sandbox.json")" ] || return 1
  # These look like secrets and are not.
  [ "$(opened .env.example src/.env.example venv/certifi/cacert.pem node_modules/a/test/b.pem src/key.ts src/environment.ts)" = ok ] && [ "$(opened node_modules/a/.env cacert.pem/a.key)" = no ] || return 1
  jq -e '.filesystem.allowRead | index("**/.env.example") and index("**/cacert.pem") and index("**/node_modules/**/*.pem")' "$REPO_ROOT/opencode/sandbox.json" >/dev/null
}
t_secrets_open() {
  copy="$(mktemp)"
  jq '.filesystem.denyRead -= ["**/.secrets", "**/*.tfstate.*"]' "$REPO_ROOT/opencode/sandbox.json" > "$copy"
  [ "$(readable "$copy" | paste -sd ' ' -)" = ".secrets/a.toml src/.secrets/a.toml infra/terraform.tfstate.backup" ]
}
t_secrets_letters() {
  guard_home && [ "$(opened .ENV .Env.Local .Secrets/x a.PEM)" = no ] || return 1
  opencode_home
  "$SETUP" >/dev/null && jq -e '.filesystem.denyRead | index("**/.[eE][nN][vV]") and index("~") and index("**/.[sS][eE][cC][rR][eE][tT][sS]")' "$APP/sandbox.json" >/dev/null
}
t_secrets_link() { guard_home && ln -s ../.env app/src/plain && [ "$(opened src/plain)" = no ]; }
# Prints what lets the app show a secret by itself, for the settings in $1 and
# the sandbox around its commands in $2.
shown() {
  jq -e '.permissions | map(select(.action == "grep" or .action == "*")) | last == {action: "grep", resource: "*", effect: "deny"}' "$1" >/dev/null || echo "a search reads closed files"
  jq -e '.filesystem.denyWrite | index("**/[aA][gG][eE][nN][tT][sS].[mM][dD]") and index("**/[cC][lL][aA][uU][dD][eE].[mM][dD]")' "$2" >/dev/null || echo "a command can make its instructions a link"
}
t_shown() {
  opencode_home
  "$SETUP" <<< y >/dev/null && [ -z "$(shown "$HOME/.config/opencode/opencode.json" "$APP/sandbox-app.json")" ] || return 1
  cd "$HOME/app" && "$APP/boxed-shell" -c ls && grep -q "sandbox-app.json$" "$FAKEBIN/settings" && opencode acp && grep -q "/sandbox.json$" "$FAKEBIN/settings"
}
t_shown_open() {
  opencode_home
  "$SETUP" <<< y >/dev/null || return 1
  [ "$(shown "$APP/opencode.json" "$APP/sandbox.json" | paste -sd '|' -)" = "a search reads closed files|a command can make its instructions a link" ]
}
# The yes comes from the guard alone, so the settings themselves only ask or refuse.
t_no_guard() {
  jq -e '.[0] == {action: "*", resource: "*", effect: "ask"} and all(.[]; .effect != "allow")' "$REPO_ROOT/opencode/desktop-permissions.json" >/dev/null
}
# Prints how OpenCode starts in each folder: with it as the project, or not at all.
starts_in() {
  local folder
  for folder in "$@"; do
    mkdir -p "$folder" && rm -f "$FAKEBIN/started"
    (cd "$folder" && opencode >/dev/null 2>&1) || true
    [ ! -e "$FAKEBIN/started" ] || echo "$folder"
  done
}
OPEN=(my-project Documents/essay Desktop/a/b library-app)
SHUT=(Library Library/LaunchAgents library/x .config .config/app Applications Desktop Documents Downloads)
t_no_git() {
  opencode_home
  "$SETUP" >/dev/null || return 1
  mkdir -p "$HOME/my-project/deep" && (cd "$HOME/my-project" && opencode) && grep -q "^$HOME/my-project " "$FAKEBIN/started" || return 1
  [ "$(starts_in "${OPEN[@]/#/$HOME/}")" = "$(printf '%s\n' "${OPEN[@]/#/$HOME/}")" ]
}
t_too_much() {
  opencode_home
  "$SETUP" >/dev/null || return 1
  [ -z "$(starts_in "${SHUT[@]/#/$HOME/}" "$WORK/elsewhere" "$HOME" "$WORK")" ] || { starts_in "${SHUT[@]/#/$HOME/}" "$WORK/elsewhere"; return 1; }
  cd "$HOME/Documents" && fails_with "make a folder for your project" opencode || return 1
  cd "$HOME" && git init -q . && fails_with "holds your home folder" opencode
}
# The guard has the same list, for the files that the app opens itself.
t_guard_folders() {
  guard_home
  local folder
  for folder in "${OPEN[@]}"; do mkdir -p "$folder" && [ "$(PROJECT="$folder" opened new)" = ok ] || { echo "$folder is shut"; return 1; }; done
  for folder in "${SHUT[@]}" . ../elsewhere-$$; do mkdir -p "$folder" && [ "$(PROJECT="$folder" opened new)" = no ] || { echo "$folder is open"; return 1; }; done
  rmdir "../elsewhere-$$"
  # In Git a folder may have any name.
  mkdir -p .dotfiles/.git && [ "$(PROJECT=.dotfiles opened new)" = ok ]
}
t_setup() {
  opencode_home
  "$SETUP" >/dev/null && "$SETUP" >/dev/null || return 1
  jq -e '.network.allowedDomains | index("100.64.0.5:8001") and index("github.com")' "$APP/sandbox.json" >/dev/null || return 1
  # macOS opens .ZED for .zed, so the sandbox must close both.
  jq -e '.filesystem.denyWrite | index("**/.[zZ][eE][dD]")' "$APP/sandbox.json" >/dev/null || return 1
  [ "$(jq -r .providers.lab.settings.baseURL "$APP/opencode.json")" = "http://100.64.0.5:8001/v1" ]
}
t_labels() {
  opencode_home
  "$SETUP" >/dev/null && [ "$(jq -r '.model, (.providers.lab | .name, .models.code.name)' "$APP/opencode.json" | paste -sd '|' -)" = "lab/code|Demo Lab|Lou Coder" ] || { cat "$APP/opencode.json"; return 1; }
}
t_size() {
  opencode_home
  "$SETUP" >/dev/null && LLM_SIZE=7000 "$SETUP" >/dev/null && [ "$(jq .providers.lab.models.code.limit.context "$APP/opencode.json")" = 7000 ]
}
t_model_off() {
  opencode_home
  fails_with "ask whoever runs the lab to make it active" env LLM_OFF=1 "$SETUP" && [ ! -e "$HOME/.local" ]
}
t_setup_fails() {
  opencode_home
  fails_with "could not install OpenCode" env NPM_DOWN=1 "$SETUP" && [ ! -e "$HOME/.local/bin/opencode" ]
}

# What Tailscale prints for a machine that was shared: its name has their network in it.
t_not_shared_yet() {
  opencode_home
  # The first look finds nothing, and the links are accepted before the second.
  out="$(ACCEPTED_AT=2 "$SETUP" <<< "")" && grep -q "Demo Lab is not on your Tailscale yet" <<< "$out" && grep -q "is set up" <<< "$out"
}
t_never_shared() {
  opencode_home
  fails_with "cannot find demo-llm and demo-web" env ACCEPTED_AT=99 "$SETUP" && [ ! -e "$HOME/.local" ] || return 1
  # Only one of the two links.
  fails_with "cannot find demo-llm and demo-web" env ONLY=demo-llm "$SETUP" && [ ! -e "$HOME/.local" ]
}
t_tailscale_app() {
  opencode_home
  mkdir -p "$APPLICATIONS/Tailscale.app/Contents/MacOS" && mv "$FAKEBIN/tailscale" "$APPLICATIONS/Tailscale.app/Contents/MacOS/Tailscale"
  PATH="$(tr ':' '\n' <<< "$PATH" | while read -r dir; do [ -e "$dir/tailscale" ] || printf '%s:' "$dir"; done)" "$SETUP" >/dev/null
}
# The agent's own settings and the app's name the web module and no other server,
# with its tools beside the others, and the sandbox lets it through.
t_web() {
  opencode_home
  "$SETUP" <<< y >/dev/null || return 1
  for settings in "$APP/opencode.json" "$HOME/.config/opencode/opencode.json"; do
    jq -e '.mcp.servers == {web: {type: "remote", url: "http://100.64.0.6:8000/mcp", oauth: false, codemode: false}}' "$settings" >/dev/null || return 1
  done
  jq -e '.network.allowedDomains | index("100.64.0.6:8000")' "$APP/sandbox.json" >/dev/null
}
t_no_web() { opencode_home; fails_with "web search does not answer" env WEB_OFF=7 "$SETUP" && [ ! -e "$HOME/.local" ]; }
# In the app the guard gives the yes, for these tools and no others.
t_web_no_question() {
  guard_home && [ "$(guard '[{"hook":"permission.evaluate","action":"web_search","effect":"ask"},{"hook":"permission.evaluate","action":"web_read","effect":"ask"},{"hook":"permission.evaluate","action":"web_write","effect":"ask"},{"hook":"permission.evaluate","action":"other_search","effect":"ask"}]' | paste -sd ' ' -)" = "allow allow ask ask" ]
}
# Prints where the sites in the sandbox.json in $1 differ from those that code
# and packages come from.
wrong_sites() {
  jq -r --args '.network.allowedDomains as $has | ($has - $ARGS.positional)[], ($ARGS.positional - $has)[]' \
    github.com '*.github.com' '*.githubusercontent.com' registry.opentofu.org '*.debian.org' pypi.org files.pythonhosted.org registry.npmjs.org < "$1"
}
t_sites() { out="$(wrong_sites "$REPO_ROOT/opencode/sandbox.json")" && [ -z "$out" ] || { echo "$out"; return 1; }; }
t_sites_wrong() {
  copy="$(mktemp)" && jq '.network.allowedDomains += ["docs.example.com"] | .network.allowedDomains -= ["pypi.org"]' "$REPO_ROOT/opencode/sandbox.json" > "$copy"
  [ "$(wrong_sites "$copy" | paste -sd ' ' -)" = "docs.example.com pypi.org" ]
}

# Prints what the settings in folder $1 leave open that they must not.
open_doors() {
  local sandbox="$1/sandbox.json" path
  for path in "~" "**/.env" "**/*.tfstate"; do
    jq -e --arg p "$path" '.filesystem.denyRead | index($p)' "$sandbox" >/dev/null || echo "$path can be read"
  done
  for path in '**/.opencode' '**/opencode.json' '**/opencode.jsonc' '**/.claude' .git/commondir '*/**/.git' '**/.zed'; do
    jq -e --arg p "$path" '.filesystem.denyWrite | index($p)' "$sandbox" >/dev/null || echo "$path can be changed"
  done
  jq -e '.filesystem.allowWrite == [".", "~/.local/share/loucoder/data"]' "$sandbox" >/dev/null || echo "more than the project can be changed"
  jq -e '.network | .allowUnixSockets == ["/tmp/claude"] and (has("allowAllUnixSockets") | not)' "$sandbox" >/dev/null || echo "the SSH keys can be reached"
  jq -e '.policies == [{action: "provider.use", resource: "*", effect: "deny"}, {action: "provider.use", resource: "lab", effect: "allow"}, {action: "experimental.permission.save", resource: "external_directory:*", effect: "deny"}, {action: "experimental.permission.save", resource: "read:/*", effect: "deny"}]' "$1/settings.json" >/dev/null || echo "another provider can be used, or a yes could be saved for the next read"
}
t_closed() { out="$(open_doors "$REPO_ROOT/opencode")"; [ -z "$out" ] || { echo "$out"; return 1; }; }
t_opened() {
  copy="$(mktemp -d)"
  jq '.filesystem.denyRead = ["**/.env", "**/*.tfstate"] | .filesystem.denyWrite -= ["**/.opencode"] | .filesystem.allowWrite += ["~"] | .network.allowAllUnixSockets = true' "$REPO_ROOT/opencode/sandbox.json" > "$copy/sandbox.json"
  jq '.policies = []' "$REPO_ROOT/opencode/settings.json" > "$copy/settings.json"
  [ "$(open_doors "$copy" | grep -c .)" = 5 ]
}

# Prints the tools that the settings in the file $1 have on but should not, and the other way around.
wrong_tools() {
  for tool in webfetch websearch execute cd cancel classify todowrite generate_image generate_video 'machine_*' 'automation_*' 'opencode_*' 'rune_*'; do
    jq -e --arg tool "$tool" '.permissions | index({action: $tool, resource: "*", effect: "deny"})' "$1" >/dev/null || echo "$tool is on"
  done
  # The app gives itself a yes for its browser, which wins over a line here, so
  # the whole plugin is off.
  jq -e '.plugins | index("-opencode.browser")' "$1" >/dev/null || echo "browser is on"
  # That plugin reads the skills of other agents in the home folder too; the
  # project's own come in by name.
  jq -e '(.plugins | index("-opencode.config.compatibility")) and .skills == [".claude/skills"]' "$1" >/dev/null || echo "skills of other agents are on"
  # write goes by the permission for edit. A yes here would hold in the desktop
  # app also when its guard does not load.
  jq -r '.permissions[] | select((.resource == "*" and (.action | IN("read", "edit", "shell", "glob", "grep", "question", "subagent", "skill"))) or .effect == "allow") | "\(.action) is off or needs no guard"' "$1"
}
t_tools() {
  opencode_home
  "$SETUP" <<< y >/dev/null || return 1
  # The app also has the line that asks about everything, and no search.
  jq '.permissions |= map(select(.effect != "ask" and .action != "grep"))' "$HOME/.config/opencode/opencode.json" > "$HOME/app.json"
  out="$(wrong_tools "$APP/opencode.json"; wrong_tools "$HOME/app.json")"
  [ -z "$out" ] || { echo "$out"; return 1; }
}
t_tools_wrong() {
  cd "$(mktemp -d)" || return 1
  jq '.permissions |= . + [{action: "grep", resource: "*", effect: "deny"}, {action: "read", resource: "x", effect: "allow"}] | .plugins = []' "$REPO_ROOT/opencode/settings.json" > settings.json
  [ "$(wrong_tools settings.json | paste -sd '|' -)" = "browser is on|skills of other agents are on|grep is off or needs no guard|read is off or needs no guard" ]
}
t_tools_shared() {
  guard_home && [ "$(guard '[{"hook":"permission.evaluate","action":"skill","effect":"ask"}]')" = ask ] || return 1
  [ "$(guard '[{"hook":"tool.execute.before","input":{"directory":"../other"}}]')" = no ]
}
# Prints where what the agent is told in the folder $1 differs from what is
# refused there. The names after printf are closed by sandbox-runtime itself. What
# is in .git is told in words, not by its paths.
# Files, since diff cannot read what <(...) gives it in the sandbox.
untold() {
  local told refused
  told="$(mktemp)"; refused="$(mktemp)"
  sed -n '/^- /p' "$1/refused.md" | grep -o '`[^`]*`' | tr -d '`' | grep -vxF "\$TMPDIR" | sort > "$told"
  { jq -r '.permissions[] | select(.action == "shell") | .resource | rtrimstr(" *")' "$1/settings.json"
    printf '%s\n' .vscode .idea .mcp.json .gitmodules
    jq -r '.filesystem | .denyRead[], .denyWrite[] | ltrimstr("**/") | select(contains(".git") | not)' "$1/sandbox.json"; } | sort -u > "$refused"
  diff "$told" "$refused"
}
t_told() {
  opencode_home
  "$SETUP" <<< y >/dev/null && cmp "$REPO_ROOT/opencode/refused.md" "$APP/refused.md" || return 1
  for settings in "$APP/opencode.json" "$HOME/.config/opencode/opencode.json"; do
    jq -e --arg told "$APP/refused.md" '.instructions == [$told]' "$settings" >/dev/null || return 1
  done
  untold "$REPO_ROOT/opencode"
}
t_told_wrong() {
  cd "$(mktemp -d)" && cp "$REPO_ROOT"/opencode/{refused.md,settings.json,sandbox.json} . || return 1
  jq '.permissions += [{action: "shell", resource: "new *", effect: "deny"}]' "$REPO_ROOT/opencode/settings.json" > settings.json
  jq '.filesystem.denyRead -= ["**/.env"]' "$REPO_ROOT/opencode/sandbox.json" > sandbox.json
  [ "$(untold . | grep '^[<>]' | sort | paste -sd '|' -)" = "< .env|> new" ]
}
t_told_anywhere() { ! grep -iE "loucoder|setup|lab" "$REPO_ROOT/opencode/refused.md"; }
# Prints the files in the folder $1 that the agent cannot change in this repo.
shut() { find "$1" -name 'opencode.json*'; }
t_open_name() { [ -f "$REPO_ROOT/opencode/settings.json" ] && [ -z "$(shut "$REPO_ROOT/opencode")" ]; }
# Runs mktemp with the arguments in the environment and on the PATH of the sandbox.
in_box() {
  sed 's|^  "$own/app/bin/node" .*|  "$@"|' "$APP/boxed" > "$WORK/open" && chmod +x "$WORK/open"
  (cd "$HOME/app" && TMPDIR="$WORK/refused" "$WORK/open" env TMPDIR="$WORK/scratch" "$@")
}
t_temporary() {
  opencode_home
  "$SETUP" >/dev/null && mkdir "$WORK/scratch" || return 1
  # On Linux the system's own would do the same, so this looks for ours.
  [ "$(in_box bash -c 'command -v mktemp')" = "$APP/bin/mktemp" ] || return 1
  [ -f "$(in_box mktemp)" ] && [ -d "$(in_box mktemp -d)" ] && [ -d "$(in_box mktemp -d -t named)" ] || return 1
  [ "$(find "$WORK/scratch" -mindepth 1 | sed 's/\.[^.]*$//' | sort | paste -sd ' ' -)" = "$WORK/scratch/named $WORK/scratch/tmp $WORK/scratch/tmp" ]
}
t_temporary_refused() {
  opencode_home
  "$SETUP" >/dev/null && ! in_box mktemp 2>/dev/null && ! in_box mktemp -d "$WORK/nowhere/x.XXXXXX" 2>/dev/null
}
t_temporary_place() {
  opencode_home
  "$SETUP" >/dev/null && mkdir "$WORK/scratch" "$WORK/own" && file="$(in_box mktemp "$WORK/own/x.XXXXXX")" && [[ "$file" = "$WORK/own/x."* ]]
}
# Every folder that programs would make in the home folder is in the data folder.
strays() { in_box env | grep -E '^(XDG_[A-Z]*|ANSIBLE_[A-Z_]*|npm_config_cache|TF_PLUGIN_CACHE_DIR)=' | grep -vE "=$HOME/.local/share/loucoder/(app/config|data/)"; }
t_programs() {
  opencode_home
  "$SETUP" >/dev/null && [ "$(readlink "$APP/bin/node")" = "$FAKEBIN/node" ] && jq -e --arg node "$FAKEBIN/node" '.filesystem.allowRead | index($node)' "$APP/sandbox.json" >/dev/null || return 1
  [ "$(in_box env | sed -n 's/^TF_CLI_CONFIG_FILE=//p')" = "$APP/tofu.rc" ] && grep -qF "\"$HOME/.terraform.d/plugin-cache\"" "$APP/tofu.rc"
}
t_programs_closed() {
  opencode_home
  "$SETUP" >/dev/null && jq -e --arg home "$HOME" '[.filesystem.allowRead[] | select(. == "~" or . == $home or . == "/")] == []' "$APP/sandbox.json" >/dev/null
}
t_home_closed() {
  opencode_home
  "$SETUP" >/dev/null && ! strays && [ "$(in_box env | grep -cE "^ANSIBLE_(HOME|REMOTE_TEMP|ASYNC_DIR)=")" = 3 ]
}
t_home_stray() {
  opencode_home
  "$SETUP" >/dev/null && sed -i.bak "s|ANSIBLE_HOME=\"[^\"]*\"|ANSIBLE_HOME=$HOME/.ansible|" "$APP/boxed" && [ "$(strays)" = "ANSIBLE_HOME=$HOME/.ansible" ]
}
# Prints what the reviewer in the settings $1 could do but should not.
loose_reviewer() {
  for tool in edit subagent question; do
    jq -e --arg tool "$tool" '.agents.reviewer | .mode == "subagent" and (.permissions | index({action: $tool, resource: "*", effect: "deny"}))' "$1" >/dev/null || echo "$tool"
  done
  jq -r '.agents.reviewer.permissions[] | select(.effect != "deny") | .action' "$1"
}
t_reviewer() {
  opencode_home
  "$SETUP" <<< y >/dev/null && [ -z "$(loose_reviewer "$APP/opencode.json"; loose_reviewer "$HOME/.config/opencode/opencode.json")" ]
}
t_reviewer_loose() {
  cd "$(mktemp -d)" || return 1
  jq '.agents.reviewer.permissions |= map(select(.action != "edit")) + [{action: "shell", resource: "*", effect: "allow"}]' "$REPO_ROOT/opencode/settings.json" > settings.json
  [ "$(loose_reviewer settings.json | paste -sd '|' -)" = "edit|shell" ]
}
t_shut_name() {
  copy="$(mktemp -d)" && cp "$REPO_ROOT/opencode/settings.json" "$copy/opencode.json"
  [ "$(shut "$copy")" = "$copy/opencode.json" ]
}

@test "opencode starts in its sandbox on the project it is called from" { t_any_project; }
@test "it opens a folder without Git too" { t_no_git; }
@test "without Git it does not open the home folder, its large folders or places whose files run by themselves" { t_too_much; }
@test "the app's guard keeps to the same folders" { t_guard_folders; }
@test "setup installs the pinned versions with the LLM's address, and can run again" { t_setup; }
@test "setup says what to do without the LLM or the network, and adds no command" { t_setup_fails; }
@test "the settings keep the agent in its project, away from the keys and on the lab's LLM" { t_closed; }
@test "settings that open any of these are caught" { t_opened; }
@test "an editor can start it, in the same sandbox and without the option it refuses" { t_editor; }
@test "an editor with no project open starts nothing" { t_editor_no_project; }
@test "setup adds OpenCode to Zed's settings once, and leaves every other line as it was" { t_zed_settings; }
@test "without Zed, setup finishes and says nothing about it" { t_no_zed; }
@test "settings it cannot add to stay as they are, and it says so" { t_zed_by_hand; }
@test "a yes installs the desktop app with its guard, and a second run asks and keeps nothing" { t_desktop; }
@test "anything but a yes leaves it out" { t_no_desktop; }
@test "settings that would win over these stop it, and a failed install says so" { t_desktop_fails; }
@test "an app that is there already keeps its settings until a yes, and a copy after it" { t_desktop_already; }
@test "an app that was deleted by hand comes back" { t_desktop_deleted; }
@test "the terminal refuses a read outside the project, and the app asks, saving no yes" { t_outside_read; }
@test "setup runs again over its own command" { t_ready; }
@test "another system, an old Node or another OpenCode stops it before anything changes" { t_not_ready; }
@test "OpenCode shows the labels of the lab and the model" { t_labels; }
@test "a chat holds what the model says it does now" { t_size; }
@test "a model that is off stops setup before it changes anything" { t_model_off; }
@test "a command of the desktop app runs in the sandbox, around its own project" { t_boxed_shell; }
@test "a command in the home folder does not run" { t_boxed_shell_refuses; }
@test "the guard lets the agent work in its project, and leaves what it does not know to the owner" { t_guard_lets_work; }
@test "the guard stops every way out of the project" { t_guard_stops; }
@test "a link that leads out of the project, or to a closed file in it, is not followed" { t_guard_links; }
@test "a read or a listing outside the project asks the owner in the app, one at a time" { t_guard_asks; }
@test "a link that leads out is a no for a read, not a question" { t_guard_link_asks; }
@test "a read elsewhere in the project's repo is a no, since the app counts it as inside" { t_guard_repo; }
@test "a link named outside the project is a no, since it would name the wrong place" { t_guard_link_outside; }
@test "a hidden file in the home or under its Library is a no, not a question" { t_guard_home_no; }
@test "a read by its full path is left to the owner, so they see the exact file" { t_guard_eval_read; }
@test "a patch outside the project is a no, not a question" { t_guard_patch; }
@test "without the guard the app asks before each action" { t_no_guard; }
@test "setup says nothing about the version the guard was tested with" { t_version_same; }
@test "setup says so when the desktop app has another version" { t_version_other; }
@test "the terminal and the app have only the tools the agent needs" { t_tools; }
@test "a tool that comes back, one that goes missing and a yes in the settings are caught" { t_tools_wrong; }
@test "the app asks before it loads a skill, and removes no worktree outside the project" { t_tools_shared; }
@test "every chat is told what is refused, and all of it" { t_told; }
@test "a rule that is not told, and one told but not there, are caught" { t_told_wrong; }
@test "what the agent is told holds in any project, not only in this repo" { t_told_anywhere; }
@test "the agent can change the settings in this repo" { t_open_name; }
@test "settings under a name the sandbox closes are caught" { t_shut_name; }
@test "a temporary file lands where the sandbox lets it" { t_temporary; }
@test "without that folder, or with a folder that is not there, it fails" { t_temporary_refused; }
@test "a place the command names itself stays as it is" { t_temporary_place; }
@test "programs keep their files out of the closed home folder" { t_home_closed; }
@test "a program that would write in the home folder is caught" { t_home_stray; }
@test "Node and OpenTofu's plugins are there for the agent" { t_programs; }
@test "what opens for them is not the home folder" { t_programs_closed; }
@test "the reviewer has no tool that changes files, asks the owner or starts another helper" { t_reviewer; }
@test "a reviewer that could, or that needs no yes, is caught" { t_reviewer_loose; }
@test "files that hold secrets are closed to commands and to the app's own tools, and look-alikes are open" { t_secrets; }
@test "a secret that a command could read is caught" { t_secrets_open; }
@test "a name in other letters is closed too" { t_secrets_letters; }
@test "a link to a secret is closed too" { t_secrets_link; }
@test "the app itself shows no secret, through a search or through its instructions" { t_shown; }
@test "settings that let it are caught" { t_shown_open; }
@test "the terminal and the app have the web module's tools, at its address" { t_web; }
@test "the app asks nothing before a search or a page" { t_web_no_question; }
@test "without the web module setup says so and changes nothing" { t_no_web; }
@test "setup makes the pictures, for the terminal always and for the app after a yes" { t_pictures; }
@test "without uv, or when it fails, setup stops, says so and adds no command" { t_no_pictures; }
@test "setup gives the app its icon once it is installed" { t_icon; }
@test "when macOS refuses the icon, setup says so and finishes" { t_icon_refused; }
@test "commands reach only the sites that code and packages come from" { t_sites; }
@test "another site in the list, or one that is missing, is caught" { t_sites_wrong; }
@test "machines that are not shared yet are looked for again, once their links are accepted" { t_not_shared_yet; }
@test "without both of them setup stops before it changes anything" { t_never_shared; }
@test "Tailscale's command is found in its app" { t_tailscale_app; }
