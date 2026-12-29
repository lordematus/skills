# Repository Instructions

## Skills

- Store every skill in its own directory under `skills/`, with its instructions in `skills/<skill-name>/SKILL.md`.
- Before doing development work, find and read the relevant skill in `skills/` and follow it explicitly. For every development task, follow [`skills/create-pull-request/SKILL.md`](skills/create-pull-request/SKILL.md).
- Do not add skill directories at the repository root or elsewhere outside `skills/`.

## Branch and pull request workflow

- Before editing files, check the current branch. Never develop or commit directly on `master` or the repository's default branch.
- If currently on the default branch, create and switch to a descriptive topic branch before making changes. If uncommitted changes are already present, preserve them when switching; do not discard or overwrite them.
- Make all task changes and commits on the topic branch. Push it and create a pull request targeting the default branch before integration.
- Do not merge a pull request unless the user explicitly asks. If a required push or pull request cannot be completed, leave the work on the topic branch and explain the blocker.
