#!/bin/bash
# Tests start.sh with a fake omarchy and claude and a local stand-in for the
# repository. Uses a temporary HOME; installs and launches nothing real.
# Needs git and util-linux 'script' (for a terminal).
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
url=https://github.com/elgertme/omarchy-ai-dev.git
fails=0

mkdir -p "$tmp/bin" "$tmp/nobin" "$tmp/seed/.claude/skills/omarchy-ai-dev"
printf '#!/bin/sh\necho "omarchy $*" >>"%s/calls"\n' "$tmp" >"$tmp/bin/omarchy"
cat >"$tmp/bin/claude" <<FAKE
#!/bin/sh
case "\$1" in
  auth) [ ! -e "$tmp/signed-out" ] ;;
  --help) echo '(choices: "auto", "manual")' ;;
  *) { echo "args=\$*"; echo "cwd=\$PWD"; [ -t 0 ] && echo tty=yes; } >"$tmp/launch" ;;
esac
FAKE
chmod +x "$tmp/bin/"*

g() { git -c user.name=t -c user.email=t@example.invalid -c init.defaultBranch=main "$@"; }
g init --quiet "$tmp/seed"
echo skill >"$tmp/seed/.claude/skills/omarchy-ai-dev/SKILL.md"
g -C "$tmp/seed" add -A
g -C "$tmp/seed" commit --quiet -m one
g clone --quiet --bare "$tmp/seed" "$tmp/remote.git"
g -C "$tmp/seed" remote add origin "$tmp/remote.git"
publish() {
  echo "$1" >>"$tmp/seed/notes"
  g -C "$tmp/seed" add -A
  g -C "$tmp/seed" commit --quiet -m "$1"
  g -C "$tmp/seed" push --quiet origin main
}

# Point the real URL at the local repository, without touching any config file.
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.file://$tmp/remote.git.insteadOf" GIT_CONFIG_VALUE_0="$url"
export GIT_CONFIG_GLOBAL=/dev/null HOME="$tmp/home"
export PATH="$tmp/bin:$PATH"
mkdir -p "$HOME"
dir="$HOME/source/omarchy-ai-dev"

run() { rm -f "$tmp/launch"; script -qec "bash '$root/start.sh' $*" /dev/null </dev/null >"$tmp/out" 2>&1; }
ok() { if "${@:2}"; then echo "ok    $1"; else echo "FAIL  $1"; sed 's/^/      /' "$tmp/out"; fails=$((fails + 1)); fi; }
launched() { [[ -f $tmp/launch ]]; }
refused() { ! run "$@" && ! launched; }
at_remote() { [[ $(git -C "$dir" rev-parse HEAD) == $(git -C "$tmp/remote.git" rev-parse main) ]]; }
on_main() { [[ $(git -C "$dir" branch --show-current) == main ]]; }

run --dry-run
ok "dry run clones and launches nothing" test ! -e "$dir" -a ! -e "$tmp/launch"

run
ok "fresh run clones" at_remote
ok "launches the skill, asking for permissions" grep -q 'args=--permission-mode manual /omarchy-ai-dev' "$tmp/launch"
ok "launches inside the checkout" grep -qF "cwd=$dir" "$tmp/launch"
ok "keeps the terminal" grep -q tty=yes "$tmp/launch"
ok "never bypasses permissions" bash -c "! grep -q dangerously '$tmp/launch'"

publish two
run
ok "rerun updates" at_remote

git -C "$dir" checkout --quiet --detach HEAD~1
publish three
run
ok "detached checkout (left by install.sh) returns to main" on_main
ok "and is updated" at_remote

echo local >"$dir/untracked"
ok "refuses extra files" refused
ok "keeps them" test -f "$dir/untracked"
rm "$dir/untracked"

g -C "$dir" commit --quiet --allow-empty -m mine
mine=$(git -C "$dir" rev-parse HEAD)
ok "refuses local commits" refused
ok "keeps them" test "$(git -C "$dir" rev-parse HEAD)" = "$mine"
git -C "$dir" checkout --quiet --detach origin/main
ok "refuses a local main with commits while detached" refused
git -C "$dir" branch --quiet -f main origin/main

git -C "$dir" config remote.origin.url https://example.invalid/other.git
ok "refuses another origin" refused
git -C "$dir" config remote.origin.url "$url"

ok "refuses a non-checkout" refused --dir "$tmp/nobin"

touch "$tmp/signed-out"
ok "stops when Claude is signed out" refused
rm "$tmp/signed-out"

rm -f "$tmp/launch"
if bash "$root/start.sh" </dev/null >"$tmp/out" 2>&1; then piped=0; else piped=1; fi
ok "stops without a terminal" test "$piped" = 1 -a ! -e "$tmp/launch"

ok "changed nothing through omarchy" test ! -e "$tmp/calls"
((!fails)) && echo "All tests passed." || { echo "$fails failed."; exit 1; }
