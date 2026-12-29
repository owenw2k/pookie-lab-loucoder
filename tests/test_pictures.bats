#!/usr/bin/env bats
# Tests for pictures/: what is made from the drawing, and where the plugins of the
# terminal and the app show it. Fakes stand in for the app and for macOS.
load lib

# Pillow is the pinned one, from uv on a Mac and from pip on GitHub.
setup_file() {
  local python="$BATS_FILE_TMPDIR/python" pins="$REPO_ROOT/pictures/requirements.txt"
  export PYTHON="$python/bin/python"
  if command -v uv >/dev/null 2>&1; then
    # In OpenCode's sandbox uv looks for its Pythons elsewhere, and there are none.
    export UV_PYTHON_INSTALL_DIR="$HOME/.local/share/uv/python"
    uv venv -q --python 3.13 "$python" && uv pip install -q --python "$PYTHON" -r "$pins"
  else
    python3 -m venv "$python" && "$python/bin/pip" install -q -r "$pins"
  fi
}

# The plugins in a folder of their own, and the pictures made from a cat: a
# white head with a red dot in the middle, on nothing.
made() {
  WORK="$(cd "$(mktemp -d)" && pwd -P)"
  cp -R "$REPO_ROOT"/pictures/. "$WORK" && cd "$WORK" || return 1
  "$PYTHON" -c 'from PIL import Image
cat = Image.new("RGBA", (200, 200)); cat.paste("white", (40, 40, 160, 160)); cat.paste("red", (80, 80, 120, 120)); cat.save("cat.png")'
  "$PYTHON" make.py cat.png "$WORK" /Demo.app
}
# Prints the color of icon.png at each of the places given, as x,y.
icon_at() {
  "$PYTHON" - "$@" <<'PY'
import sys
from PIL import Image
icon = Image.open("icon.png")
print(*("%02x%02x%02x%02x" % icon.getpixel(tuple(map(int, place.split(",")))) for place in sys.argv[1:]))
PY
}
t_made() {
  made && [ "$(icon_at 512,512 512,110 2,2)" = "ff0000ff 1c1c1eff 1c1c1e00" ] || { icon_at 512,512 512,110 2,2; return 1; }
  jq -e --arg made "$WORK" '.icon == [$made + "/set-icon.js", $made + "/icon.png", "/Demo.app"] and (.face | startswith("data:image/png;base64,"))' picture.json >/dev/null
}
# The app asks again whether to run a plugin whose files have changed.
t_made_same() { made && cp picture.json before && "$PYTHON" make.py cat.png "$WORK" /Demo.app && cmp before picture.json; }
t_not_made() {
  made || return 1
  echo words > cat.png
  ! "$PYTHON" make.py cat.png "$WORK" /Demo.app 2>/dev/null
}

# Loads the app's plugin with stand-ins for what the app gives it, and prints what
# it shows on a new chat and in one under way, or what it runs and says.
in_app() {
  cp picture.json desktop/
  mkdir -p node_modules/@opencode
  cat > node_modules/@opencode/plugin.js <<'JS'
module.exports = { defineWindow: (start) => start, defineApp: (start) => start }
JS
  cat > node_modules/@opencode/ui.js <<'JS'
module.exports = { row: (props, children) => children, image: (props) => props.src.slice(0, 14) }
JS
  node - "$WORK/desktop/$1" "${2:-true}" <<'JS'
const [, , file, works] = process.argv
const services = {
  Process: { RunAsync: async ({ program, args }) => (console.log(program, ...args), { ok: works === "true", stderr: "refused" }) },
  Console: { Error: (...words) => console.log("error:", ...words) },
}
require(file)({
  GetService: (name) => services[name],
  AddSlot: ({ at, render }) => console.log(at, ...[true, false].map((draft) => String(render({}, { draft })))),
})
JS
}
t_app_shows() { made && [[ "$(in_app init.js)" = "composer.before data:image/png "* ]]; }
t_app_under_way() { made && [[ "$(in_app init.js)" = *" null" ]]; }
t_app_icon() { made && [ "$(in_app app.js)" = "/usr/bin/osascript -l JavaScript $WORK/set-icon.js $WORK/icon.png /Demo.app" ]; }
t_app_icon_refused() { made && in_app app.js false | grep -x "error: could not set the app's icon refused" >/dev/null; }

# Only OpenCode itself can load the terminal's plugin, so this reads it.
t_terminal_shows() { made && grep -q 'before: "home.footer"' terminal/tui.tsx && grep -q 'import { face } from "./picture.json"' terminal/tui.tsx; }

@test "the app shows the picture on a new chat" { t_app_shows; }
@test "the terminal's plugin puts the picture on the start screen" { t_terminal_shows; }
@test "a chat under way does not show it" { t_app_under_way; }
@test "the app gives itself the icon when it starts" { t_app_icon; }
@test "when macOS refuses the icon, the app says so in its log" { t_app_icon_refused; }
@test "one picture gives the icon on dark gray and what the app and the terminal show" { t_made; }
@test "the same picture gives the same files" { t_made_same; }
@test "a file that is no picture stops it" { t_not_made; }
