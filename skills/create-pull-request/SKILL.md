---
name: create-pull-request
description: Use this skill whenever developing or changing code in a repository that requires changes to be proposed through a pull request.
---

# Create a Pull Request

## Required workflow

1. **Do not develop or commit directly on `master`.** Before making changes, check the current branch. If it is `master`, create and switch to a descriptive topic branch first. Keep all development commits on that topic branch.
2. Make and verify the requested changes on the topic branch.
3. Push the topic branch to the appropriate remote.
4. Create a pull request targeting `master` before integrating the changes. Include a concise summary and relevant test or verification results.
5. Do not merge the pull request unless the user explicitly asks you to.

If the repository uses a different default branch, apply the same rules to that branch: never develop or commit directly on it, and target it when creating the pull request.

If you cannot create or push a pull request (for example, because credentials or a required tool are unavailable), do not commit to the default branch. Explain the blocker and leave the work on the topic branch.
