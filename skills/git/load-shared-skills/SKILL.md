---
name: load-shared-skills
description: At the start of a task in a project that consumes shared skills as a Git submodule, safely initialize or refresh that submodule and load the relevant skill.
---

# Load Shared Skills

Use this skill before task-specific work whenever the current project consumes a shared skill collection as a Git submodule. Refresh the collection first, then read the skill relevant to the task.

## Workflow

1. Find the shared-skill submodule in `.gitmodules` or the project instructions. Use the configured path; `.opencode/skills` is a common default. If the project has no shared-skill submodule, do not add one implicitly.
2. Check the superproject status for that submodule path. If its gitlink already has local changes, preserve them and ask before changing the submodule revision.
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
8. If the update changes the submodule gitlink, keep that pointer change on the task branch and include it in the task's pull request. Do not commit directly to the consuming project's default branch.

## If the remote is unavailable

Do not reset, reinitialize, or otherwise replace the pinned revision. Use the checked-out pinned skills if they are available, and tell the user that remote refresh failed and the skills may be stale. If the submodule is uninitialized and the pinned content cannot be retrieved, stop and explain the blocker rather than proceeding as if the skill had been loaded.
