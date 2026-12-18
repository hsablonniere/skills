---
name: herdr-worktree
description: 'Create git worktrees inside their project (<repo>/.worktrees/<branch>) and open them as Herdr spaces, or move existing worktrees there (for example from ~/.herdr/worktrees). Use when the user asks for a new worktree, a branch to work on in parallel, a space for a PR or a branch, or to move, tidy or relocate worktrees. Typical phrasing: "crée un worktree pour feat-x", "ouvre la PR 1329 dans un worktree", "déplace mes worktrees dans le projet".'
---

# Worktrees inside the project

Worktrees live in `<repo>/.worktrees/<branch>` (slashes in the branch become dashes), not in Herdr's machine-wide `~/.herdr/worktrees`.
Keeping them inside the project keeps permissions and file navigation in one place.
`.worktrees/` must be in the global gitignore.
Herdr's sidebar nests these spaces under their repo through git.

Do not use Herdr's "New worktree" dialog: it writes to `worktrees.directory` (default `~/.herdr/worktrees`).
Its "Open worktree" and "Remove worktree" entries still work on these checkouts, since they read git's list.

Everything goes through `scripts/herdr-worktree.sh`, in this skill's folder.
Its last stdout line is the worktree path.

## Create

```bash
<skill folder>/scripts/herdr-worktree.sh new <branch> --from <any folder of the repo> [--base <ref>]
```

- It checks out the local branch if it exists, else creates it from `--base` (default `HEAD` of the main checkout).
- For a remote branch or a PR, fetch it first (`git fetch origin <branch>:<branch>`, or `git fetch origin pull/<n>/head:pr-<n>`), then call `new` with the local branch name.
- It opens an unfocused Herdr space on the checkout, unnamed like Herdr's own dialog, so the space follows the checkout folder.
- Pass `--no-space` when the user only wants the checkout.
- To start an agent there, pass `--no-space`, then open the space yourself: `herdr-app do space.new --folder <path> --argv '["claude"]' --task "<task>" --focus false`.
- Announce the space in one line (path and purpose).

## Move existing worktrees

```bash
<skill folder>/scripts/herdr-worktree.sh move <worktree folder>
```

It moves a linked worktree to `<repo>/.worktrees/<its folder name>` with `git worktree move`.
Uncommitted changes move with it.

- Exit code 2 means live terminals still sit inside the folder (listed on stderr). Never kill them. Tell the user which spaces they are in, let them quit the programs or `cd` out, then retry.
- Git refuses locked worktrees and worktrees with submodules: report its message as is.
- After the move, the script lists the Herdr spaces still made on the old folder. A space's folder cannot be changed: offer to close each one and to open a new space on the new path. Close a space only with the user's agreement (`herdr-app do space.close --id <id> --confirmed true`), it ends its terminals.
- Claude Code keeps session history per folder (`~/.claude/projects/<path with dashes>`), so sessions started in the old folder cannot be resumed from the new one. Say so before moving a worktree with an agent session the user may want to resume.

To list candidates, run `git -C <repo> worktree list` and keep the linked ones outside `<repo>/.worktrees/`.
Move them one at a time and report each result.

## Remove

```bash
git -C <repo> worktree remove <path>
```

Git refuses when there are uncommitted changes: ask before adding `--force`.
Close the matching Herdr space only with the user's agreement.
