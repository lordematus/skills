.PHONY: setup-gh

setup-gh:
	@command -v brew >/dev/null 2>&1 || { echo "Homebrew is required. Install it from https://brew.sh/ and try again."; exit 1; }
	@if ! command -v gh >/dev/null 2>&1; then \
		brew install gh; \
	else \
		echo "GitHub CLI (gh) is already installed."; \
	fi
	@if gh auth status >/dev/null 2>&1; then \
		echo "GitHub CLI is already authenticated."; \
	else \
		gh auth login; \
	fi
