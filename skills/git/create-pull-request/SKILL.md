---
name: create-pull-request
description: Use this skill for development work that must be proposed through a pull request; prepare and create the pull request with GitHub CLI.
---

# Create a Pull Request

## Required workflow

1. **Do not develop or commit directly on the default branch.** Identify the repository's default branch and check the current branch before making changes.
2. Before creating a new topic branch, update the local default branch from `origin`: switch to the default branch when it is safe to do so, then run `git pull --ff-only origin <default-branch>`. Create the topic branch from that updated branch. Do not discard or overwrite uncommitted changes to switch branches; preserve them safely first.
3. Make and verify the requested changes on the topic branch. Keep all development commits there.
4. Before creating or updating a pull request, run `git fetch origin` and check whether the topic branch is based on the latest `origin/<default-branch>`. If the remote default branch has advanced since the topic branch was created, update the topic branch from the latest default branch before proceeding. Never pull the default branch while checked out on the topic branch.
5. Ensure GitHub CLI (`gh`) is installed and authenticated. This repository's README documents Homebrew installation. Check with `gh auth status`; if authentication is missing, ask the user to complete `gh auth login` rather than handling or storing credentials yourself.
6. Push the topic branch to the appropriate remote.
7. Create a pull request targeting the repository's default branch with `gh pr create`. Do not hard-code `master` or `main`; determine the correct target for this repository.
8. Write a useful pull request title and description. The description must summarize the motivation and changes, list relevant verification performed (or say what was not run), and mention any known risks or follow-up work. Do not use an empty or generic description. Use `gh pr create --title ... --body ...` (or `--body-file` for a longer description).
9. Report the resulting pull request URL. Do not merge the pull request unless the user explicitly asks you to.

If `gh` is unavailable, attempt the documented Homebrew installation when appropriate. If installation, authentication, pushing, or pull request creation is blocked, do not commit to the default branch; explain the blocker and leave the work on the topic branch.
