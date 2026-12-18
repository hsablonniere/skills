#!/usr/bin/env bash
# Keep git worktrees inside their project, in <repo>/.worktrees/<branch>, and
# show them as Herdr spaces.
#
# Herdr's own "New worktree" dialog puts checkouts in one folder for the whole
# machine (worktrees.directory, default ~/.herdr/worktrees/<repo>/<branch>).
# This script is the per-project alternative (skill herdr-worktree). The sidebar nests a worktree
# space under its repo through git, wherever the checkout lives.
#
# Usage:
#   herdr-worktree.sh new <branch> [--from <dir>] [--base <ref>] [--no-space]
#       Create <repo>/.worktrees/<branch> (slashes become dashes) for <branch>,
#       checking out the local branch if it exists, else creating it from
#       --base (default HEAD). Then open a Herdr space on it, unfocused, unless
#       --no-space. <dir> is any folder of the repo (default: current folder).
#   herdr-worktree.sh move <worktree-dir>
#       Move an existing linked worktree to <repo>/.worktrees/<name>, <name>
#       being its current folder name. Refuses while a live terminal sits
#       inside it. Prints the Herdr spaces still made on the old folder.
#   herdr-worktree.sh path <branch> [--from <dir>]
#       Print where `new` would put <branch>.
#
# The new path is printed on stdout as the last line.

set -euo pipefail

die() { echo "herdr-worktree: $*" >&2; exit 1; }

# The repo's main checkout, from any folder of the repo or of its worktrees.
main_of() {
    local common
    common=$(git -C "$1" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) ||
        die "$1 is not in a git repository"
    [[ "$common" == */.git ]] || die "bare or unusual layout ($common), not supported"
    echo "${common%/.git}"
}

slug() { echo "${1//\//-}"; }

# Live terminals whose current folder is inside $1 (hc knows every terminal,
# shown or not). `hc ls` only has the launch folder; `hc get` has the current one.
live_inside() {
    local t
    for t in $(hc ls --json | jq -r '.terminals[] | select(.state == "live") | .address'); do
        hc get "$t" --json 2>/dev/null | jq -r --arg d "$1" '
            (.foreground.cwd // .cwd) as $cwd
            | select($cwd != null and ($cwd == $d or ($cwd | startswith($d + "/"))))
            | "\(.address) \(.where // "") \($cwd)"'
    done
}

# Herdr spaces made on folder $1.
spaces_on() {
    herdr-app ls 2>/dev/null | jq -r --arg d "$1" '
        .spaces[] | select(.machine == null and .folder == $d) | "\(.id) \(.name // "")"'
}

cmd=${1:-}
shift || true

case "$cmd" in
new | path)
    branch=
    from=$PWD
    base=HEAD
    space=1
    while [[ $# -gt 0 ]]; do
        case "$1" in
        --from) from=$2; shift 2 ;;
        --base) base=$2; shift 2 ;;
        --no-space) space=0; shift ;;
        -*) die "unknown option $1" ;;
        *) [[ -z "$branch" ]] || die "one branch only"; branch=$1; shift ;;
        esac
    done
    [[ -n "$branch" ]] || die "missing branch name"
    git check-ref-format --branch "$branch" >/dev/null || die "invalid branch name: $branch"
    main=$(main_of "$from")
    dest="$main/.worktrees/$(slug "$branch")"

    if [[ "$cmd" == path ]]; then
        echo "$dest"
        exit 0
    fi

    [[ ! -e "$dest" ]] || die "$dest already exists"
    mkdir -p "$main/.worktrees"
    if git -C "$main" show-ref --verify --quiet "refs/heads/$branch"; then
        git -C "$main" worktree add "$dest" "$branch" >&2
    else
        git -C "$main" worktree add -b "$branch" "$dest" "$base" >&2
    fi

    if [[ $space == 1 ]]; then
        # Unnamed, like Herdr's own dialog: the space follows the checkout folder.
        herdr-app do space.new --folder "$dest" --focus false >&2 ||
            echo "herdr-worktree: worktree created, but opening the Herdr space failed" >&2
    fi
    echo "$dest"
    ;;

move)
    [[ $# -eq 1 ]] || die "usage: move <worktree-dir>"
    src=$(cd "$1" && pwd -P) || die "$1 does not exist"
    top=$(git -C "$src" rev-parse --show-toplevel)
    [[ "$top" == "$src" ]] || die "$src is not the top of a worktree (top is $top)"
    main=$(main_of "$src")
    [[ "$src" != "$main" ]] || die "$src is the main checkout, not a linked worktree"
    dest="$main/.worktrees/$(basename "$src")"
    [[ "$src" != "$dest" ]] || { echo "already in place" >&2; echo "$dest"; exit 0; }
    [[ ! -e "$dest" ]] || die "$dest already exists"

    busy=$(live_inside "$src")
    if [[ -n "$busy" ]]; then
        echo "Live terminals inside $src (close or cd them first):" >&2
        echo "$busy" >&2
        exit 2
    fi

    mkdir -p "$main/.worktrees"
    # git refuses locked worktrees and worktrees with submodules: it says why.
    git -C "$main" worktree move "$src" "$dest" >&2

    stale=$(spaces_on "$src")
    if [[ -n "$stale" ]]; then
        echo "Herdr spaces still made on the old folder (close them, then open $dest):" >&2
        echo "$stale" >&2
    fi
    echo "$dest"
    ;;

*)
    sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//' >&2
    exit 1
    ;;
esac
