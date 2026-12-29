---
name: load-shared-skills
description: At the start of a task in a project that consumes shared skills as a Git submodule, safely initialize or refresh that submodule and load the relevant skill.
---

# Load Shared Skills

Use this skill before task-specific work whenever the current project consumes a shared skill collection as a Git submodule. Refresh the collection first, then read the skill relevant to the task.

## Workflow

1. Find the shared-skill submodule in `.gitmodules` or the project instructions. Use the configured path and source when available. If none is configured, use `https://github.com/lordematus/skills.git`, its `main` branch, and `.opencode/skills` as defaults.
   - If the submodule is absent, check for pre-existing changes to `.gitmodules` and inspect the target path. Do not replace or move an existing directory or files; preserve them and ask the user before proceeding if `.gitmodules` has local changes or the path is occupied.
   - If the target path is absent, add the submodule:

     ```sh
     git submodule add --branch main https://github.com/lordematus/skills.git .opencode/skills
     ```

     Substitute the configured source, branch, and path when the project specifies different values. Tell the user that the submodule was added, and include the `.gitmodules` change and gitlink in the task's pull request.
2. Check the superproject status for that submodule path before refreshing it. If its gitlink already has local changes, preserve them and ask before changing the revision. The gitlink created by this workflow when adding a missing submodule is intentional; keep it for the task's pull request.
3. Check whether the submodule is initialized. If it is uninitialized, initialize it at the revision pinned by the superproject:

   ```sh
   git submodule status -- <skills-path>
   git submodule update --init -- <skills-path>
   ```

   Run the update only when status shows the submodule is uninitialized. Do not use a forced checkout or discard local files.
4. Check the submodule's own working tree, including untracked files:

   ```sh
   git -C <skills-path> status --short --branch --untracked-files=all
   ```

   If it has local changes, do not fetch-and-merge over them. Preserve them or ask the user how to proceed.
5. Determine the source repository's remote and target branch from `.gitmodules` configuration or the remote's default branch. Fetch that branch and compare it with the checked-out submodule revision:

   ```sh
   git -C <skills-path> fetch <remote> <branch>
   git -C <skills-path> rev-parse HEAD
   git -C <skills-path> rev-parse FETCH_HEAD
   ```

   Compare `HEAD` with `FETCH_HEAD`. If they differ, use `git -C <skills-path> merge-base --is-ancestor HEAD FETCH_HEAD` to determine whether the checkout is behind. Do not assume the branch is named `main` if the project configures a different branch.
6. If the checked-out revision is behind the fetched target branch and both the submodule and its superproject path are clean, update it from the superproject root:

   ```sh
   git submodule update --remote --merge -- <skills-path>
   ```

   If it is already current, leave it unchanged. If it is ahead of or has diverged from the target branch, do not rewrite or discard commits; preserve the state and ask before proceeding.
7. After refreshing, read the relevant skill from the submodule and follow it before working on the task. The shared-skill repository is the source of truth: do not copy skill files into the consuming project. If a skill needs changing, update it in its source repository through that repository's workflow.
8. If refreshing or adding the submodule changes its gitlink, keep that pointer change on the task branch and include it (and any `.gitmodules` change) in the task's pull request. Do not commit directly to the consuming project's default branch.

## If the remote is unavailable

Do not reset, reinitialize, or otherwise replace the pinned revision. Use the checked-out pinned skills if they are available, and tell the user that remote refresh failed and the skills may be stale. If the submodule is uninitialized and the pinned content cannot be retrieved, stop and explain the blocker rather than proceeding as if the skill had been loaded.
