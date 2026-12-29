#!/usr/bin/env bats
# Tests for install, run as people run it: through a pipe. Fakes stand in for
# Homebrew, Tailscale and setup, and a repo in a folder for the one on GitHub.
load lib

new_mac() {
  WORK="$(cd "$(mktemp -d)" && pwd -P)"
  BIN="$WORK/bin"
  mkdir -p "$BIN" "$WORK/home" "$WORK/apps" "$WORK/repo"
  # Only what a Mac has by itself.
  for program in bash sh cat grep tail mkdir chmod dirname cp touch git; do ln -s "$(command -v "$program")" "$BIN/$program"; done
  printf '#!/bin/sh\necho "${OS_NAME:-Darwin}"\n' > "$BIN/uname"
  printf '#!/bin/sh\necho "open $*" >> "%s/log"\n' "$WORK" > "$BIN/open"
  cat > "$WORK/brew" <<FAKE
#!/bin/sh
[ "\$1" != shellenv ] || { echo "export PATH=\"$WORK/homebrew:\\\$PATH\""; exit; }
[ -z "\${BREW_DOWN:-}" ] || exit 1
[ "\$1" != --prefix ] || { echo "$WORK/homebrew/opt/\$2"; exit; }
echo "brew \$*" >> "$WORK/log"
for last; do :; done
case "\$last" in tailscale-app) mkdir "$WORK/apps/Tailscale.app" ;; *) mkdir -p "$WORK/homebrew/opt/\$last/bin" && printf '#!/bin/sh\n' > "$WORK/homebrew/\$last" && chmod +x "$WORK/homebrew/\$last" && $(command -v ln) -s "$WORK/homebrew/\$last" "$WORK/homebrew/opt/\$last/bin/\$last"
  [ "\$last" != git ] || $(command -v ln) -sf "$(command -v git)" "$WORK/homebrew/git" ;; esac
FAKE
  # The page of Homebrew's own installer.
  printf '#!/bin/sh\n[ -z "${CURL_DOWN:-}" ] || exit 1\necho "echo homebrew >> %s/log; mkdir %s/homebrew; cp %s/brew %s/homebrew/brew; chmod +x %s/homebrew/brew"\n' "$WORK" "$WORK" "$WORK" "$WORK" "$WORK" > "$BIN/curl"
  chmod +x "$BIN"/{uname,open,curl}
  printf '#!/bin/bash\nread -r answer; echo "setup $answer" >> "%s/log"; exit "${SETUP_FAILS:-0}"\n' "$WORK" > "$WORK/repo/setup"
  chmod +x "$WORK/repo/setup"
  export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_SYSTEM=/dev/null
  git config --global user.name test && git config --global user.email test@example.invalid
  git init -q -b main "$WORK/repo" && git -C "$WORK/repo" add -A && git -C "$WORK/repo" commit -q -m one
  printf '\ntyped\n' > "$WORK/terminal"
  export HOME="$WORK/home" APPLICATIONS="$WORK/apps" BREW_PLACES="$WORK/nowhere/brew $WORK/homebrew/brew"
  export LOUCODER_REPO="file://$WORK/repo" TERMINAL="$WORK/terminal"
}
# shellcheck disable=SC2120 # some tests set a variable for it, through fails_with
run_install() { env PATH="$BIN" "$@" bash < "$REPO_ROOT/install"; }

t_new() {
  new_mac && run_install >/dev/null || return 1
  [ "$(cat "$WORK/log")" = "homebrew
brew install --quiet jq
brew install --quiet node
brew install --quiet uv
brew install --quiet --cask tailscale-app
open $WORK/apps/Tailscale.app
setup " ] || { cat "$WORK/log"; return 1; }
  [ "$(cat "$HOME/.zprofile")" = "eval \"\$($WORK/homebrew/brew shellenv)\"
export PATH=\"\$HOME/.local/bin:\$PATH\"" ]
}
t_again() {
  new_mac && run_install >/dev/null && cp "$HOME/.zprofile" "$WORK/before" && rm "$WORK/log" || return 1
  echo two > "$WORK/repo/new" && git -C "$WORK/repo" add -A && git -C "$WORK/repo" commit -q -m two
  run_install >/dev/null && [ "$(cat "$WORK/log")" = "setup " ] && cmp "$WORK/before" "$HOME/.zprofile" && [ -f "$HOME/.local/share/loucoder/source/new" ]
}
# Programs that are there and do not do: Apple's git without its tools, an old Node.
t_not_working() {
  new_mac && mkdir "$WORK/apps/Tailscale.app" && rm "$BIN/git" || return 1
  for program in git node; do printf '#!/bin/sh\nexit 1\n' > "$BIN/$program" && chmod +x "$BIN/$program"; done
  run_install >/dev/null && grep -q "brew install --quiet git" "$WORK/log" && grep -q "brew install --quiet node" "$WORK/log" && grep -q "^setup" "$WORK/log"
}
t_profile() {
  new_mac && printf 'export MINE=1' > "$HOME/.zprofile" && run_install >/dev/null && [ "$(head -1 "$HOME/.zprofile")" = "export MINE=1" ] && [ "$(wc -l < "$HOME/.zprofile")" -eq 3 ]
}
t_other_system() { new_mac && fails_with "on a Mac only" run_install OS_NAME=Linux && [ ! -e "$WORK/log" ]; }
t_says_why() {
  new_mac && fails_with "could not download Homebrew" run_install CURL_DOWN=1 && fails_with "could not install jq" run_install BREW_DOWN=1 || return 1
  fails_with "could not download LouCoder" run_install LOUCODER_REPO="file://$WORK/nowhere" && fails_with "is not set up yet" run_install SETUP_FAILS=1
}
# Every line that does something is in main, which the last line calls.
t_half() {
  new_mac && lines="$(($(wc -l < "$REPO_ROOT/install") - 1))" || return 1
  [ "$(tail -1 "$REPO_ROOT/install")" = main ] && head -"$lines" "$REPO_ROOT/install" | env PATH="$BIN" bash && [ ! -e "$WORK/log" ]
}

@test "a new Mac gets what is missing, then LouCoder" { t_new; }
@test "a second run only brings LouCoder up to date" { t_again; }
@test "a git or a Node that does not do is replaced" { t_not_working; }
@test "a line of your own in .zprofile stays whole" { t_profile; }
@test "another system stops it before anything changes" { t_other_system; }
@test "each step that fails says so" { t_says_why; }
@test "half a download runs nothing" { t_half; }
