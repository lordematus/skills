# Personal Skills

A collection of reusable skills for the everyday tasks I handle in my personal workflows. This repository is a home for practical instructions and tools that make those tasks easier and more consistent.

Skills will be added here over time as they become useful.

## Setup for automatic pull requests

The `create-pull-request` skill uses GitHub CLI (`gh`) to push topic branches and create pull requests with a useful title and description. On macOS, install Homebrew if it is not already available, then run:

```sh
make setup-gh
```

The `setup-gh` target installs `gh` with Homebrew if needed and starts `gh auth login` if you are not authenticated yet. Complete the interactive login when prompted. Automatic pull request creation requires `gh` to be installed and authenticated.
