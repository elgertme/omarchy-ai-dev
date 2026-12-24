#!/bin/bash
# One-shot start: clone or update this repository, then open Claude Code in it
# with the setup skill. Changes nothing else; the skill asks before it does.
set -euo pipefail

REPO_URL=https://github.com/elgertme/omarchy-ai-dev.git
SKILL=omarchy-ai-dev

usage() {
  cat <<'USAGE'
Usage: start.sh [--dry-run] [--dir <path>]

  --dry-run      Check prerequisites and report; change and launch nothing
  --dir <path>   Checkout location (default ~/source/omarchy-ai-dev)
USAGE
}

say() { printf '%s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
# Public repository: never send or ask for credentials.
public_git() { GIT_TERMINAL_PROMPT=0 git -c credential.helper= "$@"; }

# Reuse only a clean checkout of exactly this repository.
check_checkout() {
  local dir=$1 origin
  [[ -d $dir/.git ]] || die "$dir exists and is not a Git checkout. Move it or use --dir."
  origin=$(git -C "$dir" config --get remote.origin.url || true)
  [[ $origin == "$REPO_URL" ]] || die "$dir has a different origin. Move it or use --dir."
  [[ -z $(git --no-optional-locks -C "$dir" status --porcelain) ]] ||
    die "$dir has local changes or extra files. Nothing was overwritten."
}

# Fast-forward to main. Refuses rather than leave any local commit behind.
update_checkout() {
  local dir=$1
  check_checkout "$dir"
  public_git -C "$dir" fetch --quiet origin || die "Could not reach $REPO_URL."
  git -C "$dir" merge-base --is-ancestor HEAD origin/main ||
    die "$dir has commits that are not on origin/main. Nothing was changed."
  if git -C "$dir" show-ref --verify --quiet refs/heads/main; then
    git -C "$dir" merge-base --is-ancestor main origin/main ||
      die "The local main branch in $dir has its own commits. Nothing was changed."
    git -C "$dir" switch --quiet main
  else
    git -C "$dir" switch --quiet --create main --track origin/main
  fi
  git -C "$dir" merge --quiet --ff-only origin/main
}

main() {
  local dry=0 dir="$HOME/source/omarchy-ai-dev" missing=0 mode=default

  while (($#)); do
    case "$1" in
      --dry-run) dry=1 ;;
      --dir) [[ -n ${2:-} ]] || die "--dir needs a path."; dir=$2; shift ;;
      -h | --help) usage; return 0 ;;
      *) usage >&2; return 2 ;;
    esac
    shift
  done

  ((EUID != 0)) || die "Run as your normal user, not root."
  [[ $dir == /* ]] || die "--dir must be an absolute path."
  command -v omarchy >/dev/null || die "This is not Omarchy."

  if ! command -v claude >/dev/null; then
    say "Missing: Claude Code. Install > AI > CLI > Claude Code, then run 'claude' to sign in."
    missing=1
  elif ! claude auth status >/dev/null 2>&1; then
    say "Missing: Claude Code sign-in. Run 'claude', sign in, then run this again."
    missing=1
  fi
  ((!missing)) || return 1

  if ((dry)); then
    say "Prerequisites: Omarchy and a signed-in Claude Code."
    command -v git >/dev/null || say "Would install Git: omarchy pkg add git"
    if [[ -e $dir ]]; then
      command -v git >/dev/null || die "$dir exists but Git is missing."
      check_checkout "$dir"
      say "Would update the checkout in $dir to the latest main."
    else
      say "Would clone $REPO_URL to $dir."
    fi
    say "Would open Claude Code there and run /$SKILL."
    say "Nothing was changed."
    return 0
  fi

  [[ -t 0 && -t 1 ]] ||
    die "Needs an interactive terminal. Download the script and run it; do not pipe it into bash."

  if ! command -v git >/dev/null; then
    say "Installing Git..."
    omarchy pkg add git
  fi

  if [[ -e $dir ]]; then
    update_checkout "$dir"
  else
    mkdir -p -- "$(dirname -- "$dir")"
    public_git clone --quiet "$REPO_URL" "$dir" || die "Could not clone $REPO_URL."
  fi
  [[ -f $dir/.claude/skills/$SKILL/SKILL.md ]] || die "The setup skill is missing from $dir."

  # Ask before acting, whatever the saved default is. Older releases call this
  # mode "default", newer ones "manual".
  if claude --help 2>/dev/null | grep -q '"manual"'; then mode=manual; fi

  cd -- "$dir"
  say "Opening Claude Code in $dir..."
  exec claude --permission-mode "$mode" "/$SKILL"
}

# Everything is defined before anything runs, so a partial download does nothing.
main "$@"
