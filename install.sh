#!/bin/bash
# One-command post-setup launcher: run it after the manual steps in README.md.
# Gets this repository at a pinned commit and runs scripts/bootstrap.sh.
# Dry run unless --apply is given.
# DRAFT: the --apply path has never been run.
set -euo pipefail

REPO_URL=https://github.com/elgertme/omarchy-ai-dev.git
APPROVED_REF=31071e7e712c37dcf45df5f66120695679866e9e # reviewed scripts/
TMP_CLONE=""

usage() {
  cat <<'USAGE'
Usage: install.sh [--dry-run | --apply --isolated-network-confirmed] [options]

  --dry-run                     Default: report state and planned steps only
  --apply                       Make changes (local terminal)
  --isolated-network-confirmed  Required with --apply
  --update                      Run the Omarchy system update first
  --skip-github                 Skip Git identity and GitHub sign-in
  --dir <path>                  Checkout location (default ~/source/omarchy-ai-dev)
  --ref <40-character commit>   Use another commit of this repository
USAGE
}

say() { printf '%s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
cleanup() { [[ -z $TMP_CLONE ]] || rm -rf -- "$TMP_CLONE"; }
# Public repository: never send or ask for credentials.
public_git() { GIT_TERMINAL_PROMPT=0 git -c credential.helper= "$@"; }

# Refuse anything that is not a clean checkout of exactly this repository.
check_checkout() {
  local dir=$1 origin
  [[ -d $dir/.git ]] || die "$dir exists and is not a Git checkout. Move it or use --dir."
  origin=$(git -C "$dir" config --get remote.origin.url || true)
  [[ $origin == "$REPO_URL" ]] || die "$dir has a different origin. Move it or use --dir."
  [[ -z $(git --no-optional-locks -C "$dir" status --porcelain) ]] ||
    die "$dir has local changes or extra files. Nothing was overwritten."
}

clone_at_ref() {
  local dir=$1 ref=$2
  public_git clone --quiet "$REPO_URL" "$dir"
  checkout_ref "$dir" "$ref"
}

checkout_ref() {
  local dir=$1 ref=$2
  if ! git -C "$dir" cat-file -e "$ref^{commit}" 2>/dev/null; then
    public_git -C "$dir" fetch --quiet origin
  fi
  git -C "$dir" merge-base --is-ancestor "$ref" origin/main 2>/dev/null ||
    die "Commit $ref is not part of the repository's main branch."
  git -C "$dir" checkout --quiet --detach "$ref"
}

main() {
  local apply=0 dry=0 isolated=0
  local dir="$HOME/source/omarchy-ai-dev" ref=$APPROVED_REF rc=0
  local -a args=()

  while (($#)); do
    case "$1" in
      --dry-run) dry=1 ;;
      --apply) apply=1 ;;
      --isolated-network-confirmed) isolated=1 ;;
      --update | --skip-github) args+=("$1") ;;
      --dir) [[ -n ${2:-} ]] || die "--dir needs a path."; dir=$2; shift ;;
      --ref) [[ -n ${2:-} ]] || die "--ref needs a commit."; ref=$2; shift ;;
      -h | --help) usage; return 0 ;;
      *) usage >&2; return 2 ;;
    esac
    shift
  done

  ((EUID != 0)) || die "Run as your normal user, not root."
  command -v omarchy >/dev/null || die "This is not Omarchy."
  ((!(apply && dry))) || die "Choose --dry-run or --apply, not both."
  [[ $ref =~ ^[0-9a-f]{40}$ ]] || die "--ref must be a full commit hash."
  [[ $dir == /* ]] || die "--dir must be an absolute path."
  if ((apply)); then
    ((isolated)) || die "--apply needs --isolated-network-confirmed."
    [[ -t 0 && -t 1 ]] || die "--apply needs an interactive terminal."
  fi

  say "Repository:  $REPO_URL"
  say "Commit:      $ref"
  say "Checkout:    $dir"

  if ((!apply)); then
    if ! command -v git >/dev/null; then
      say "Git is missing. --apply would run 'omarchy pkg add git', clone, then run bootstrap."
      say "Nothing was changed."
      return 0
    fi
    [[ ! -e $dir ]] || check_checkout "$dir"
    if [[ ! -e $dir || $(git -C "$dir" rev-parse HEAD) != "$ref" ]]; then
      TMP_CLONE=$(mktemp -d)
      trap cleanup EXIT
      clone_at_ref "$TMP_CLONE/repo" "$ref"
      say "Dry run from a temporary copy, removed afterwards; $dir is left alone."
      "$TMP_CLONE/repo/scripts/bootstrap.sh" "${args[@]}"
    else
      "$dir/scripts/bootstrap.sh" "${args[@]}"
    fi
    return
  fi

  if ! command -v git >/dev/null; then
    say "Installing Git..."
    omarchy pkg add git
  fi
  if [[ -e $dir ]]; then
    check_checkout "$dir"
    checkout_ref "$dir" "$ref"
  else
    mkdir -p -- "$(dirname -- "$dir")"
    clone_at_ref "$dir" "$ref"
  fi

  args=(--apply --isolated-network-confirmed "${args[@]}")
  "$dir/scripts/bootstrap.sh" "${args[@]}" || rc=$?
  if ((rc != 0)); then
    say ""
    say "Stopped (status $rc). After doing what is asked above, continue with:"
    say "  $(printf '%q ' "$dir/scripts/bootstrap.sh" "${args[@]}")"
  fi
  return "$rc"
}

# Everything is defined before anything runs, so a partial download does nothing.
main "$@"
