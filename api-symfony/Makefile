-include templates/ops/docker/.env
-include templates/ops/docker/.env.local
export DEV_IMAGE

DEV_IMAGE ?= dev-tools
_TTY := $(shell [ -t 0 ] && printf -- '-t')
_DOCKER_DEV_TOOLS_RUN = docker run --rm $(_TTY) -v "$$(pwd):/work" -w /work -e PYTHONPYCACHEPREFIX=/work/var/cache/pycache --user "$$(id -u):$$(id -g)" $(DEV_IMAGE)

comma := ,

# highlights command ($2) run inside docker ($1)
log_c = printf "\033[2m  $$ %s\033[0m \033[36m%s\033[0m\n" "$(1)" "$(2)"

.DEFAULT_GOAL := help

##@ ── Docker image ────────────────────────────────────────────────────────────

.PHONY: tools-build
tools-build: ## Build the dev toolbox image from ops/docker/dev-tools/Dockerfile
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: tools-ensure
tools-ensure: ## Build the dev toolbox image when it is missing or its inputs changed
	@$(MAKE) --no-print-directory -C templates $@

##@ ── Tests & quality ─────────────────────────────────────────────────────────

.PHONY: clean
clean: ## clean every generated files
	@! [ -d var ] || { printf 'Removing directory var/ … '; rm -r var; printf 'done\n'; }
	@printf 'Removing directories __pycache__ … '
	@find . -type d \( -path ./templates -o -path ./.git \) -prune -o -type d -name __pycache__ -exec rm -r {} +
	@printf 'done\n'
	@printf 'Cleaning templates/\n'
	@$(MAKE) --no-print-directory -C templates $@
	@printf 'Cleaning templates/ done\n'

.PHONY: lint
lint: lint-shell lint-github-workflows lint-prettier ## Run all linters

.PHONY: fix
fix: fix-github-workflows fix-prettier ## Run all auto-fixers

.PHONY: test
test: test-python test-shell ## Run the full test suite

.PHONY: coverage
coverage: coverage-python coverage-shell ## Run the full coverage suite

.PHONY: lint-shell
lint-shell: tools-ensure ## Run shellcheck on bin and lib folders
	@SHELL_SCRIPTS="$(shell git ls-files -z --cached --others --exclude-standard -- \
									':(exclude)templates/**' \
									':(exclude)tests/**' \
						   | xargs -0 -I{} sh -c '[ -f "$$1" ] && printf "%s\0" "$$1"' _ {} \
						   | xargs -0 awk 'FNR==1 && /^#!.*sh/ { print FILENAME }')"; \
	[ -n "$$SHELL_SCRIPTS" ] || { printf 'No shell scripts to lint.\n'; exit 0; }; \
	$(call log_c,$(_DOCKER_DEV_TOOLS_RUN),shellcheck --rcfile=dev-tools/.shellcheckrc -a $$SHELL_SCRIPTS); \
	$(_DOCKER_DEV_TOOLS_RUN) shellcheck --rcfile=dev-tools/.shellcheckrc -a $$SHELL_SCRIPTS
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: lint-github-workflows
lint-github-workflows: ## Scan GitHub workflow files for issues
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: lint-prettier
lint-prettier: tools-ensure ## Check formatting with Prettier (JSON, YAML, Markdown, JS)
	@$(call log_c,$(_DOCKER_DEV_TOOLS_RUN),prettier \
		--config dev-tools/prettier.config.cjs \
		--ignore-path dev-tools/.prettierignore \
		--cache --cache-strategy metadata --cache-location=var/cache/.prettier-cache \
		--check "**/*.{json$(comma)yaml$(comma)yml$(comma)md$(comma)js$(comma)cjs}")
	@$(_DOCKER_DEV_TOOLS_RUN) prettier \
		--config dev-tools/prettier.config.cjs \
		--ignore-path dev-tools/.prettierignore \
		--cache --cache-strategy metadata --cache-location=var/cache/.prettier-cache \
		--check "**/*.{json,yaml,yml,md,js,cjs}"
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: fix-github-workflows
fix-github-workflows: ## Format GitHub workflow files in place
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: github-actions-outdated
github-actions-outdated: ## Reports outdated github actions
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: github-actions-update
github-actions-update: ## Update GitHub actions version in GitHub workflow files
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: fix-prettier
fix-prettier: tools-ensure ## Format files in place with Prettier (JSON, YAML, Markdown, JS)
	@$(call log_c,$(_DOCKER_DEV_TOOLS_RUN),prettier \
		--config dev-tools/prettier.config.cjs \
		--ignore-path dev-tools/.prettierignore \
		--cache --cache-strategy metadata --cache-location=var/cache/.prettier-cache \
		--write "**/*.{json$(comma)yaml$(comma)yml$(comma)md$(comma)js$(comma)cjs}")
	@$(_DOCKER_DEV_TOOLS_RUN) prettier  \
		--config dev-tools/prettier.config.cjs \
		--ignore-path dev-tools/.prettierignore \
		--cache --cache-strategy metadata --cache-location=var/cache/.prettier-cache \
		--write "**/*.{json,yaml,yml,md,js,cjs}" | grep -v '(unchanged)' || true
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: test-python
test-python: tools-ensure ## Run the Python test suite
	@$(call log_c, $(_DOCKER_DEV_TOOLS_RUN),cd dev-tools && pytest -c pyproject.toml ../tests/python)
	@$(_DOCKER_DEV_TOOLS_RUN) bash -c 'cd dev-tools && pytest -c pyproject.toml ../tests/python'
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: test-shell
test-shell: tools-ensure ## Run the shellspec unit test suite for bin/ and lib/
	@$(call log_c, $(_DOCKER_DEV_TOOLS_RUN),shellspec /tests/shell)
	@$(_DOCKER_DEV_TOOLS_RUN) shellspec tests/shell
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: test-shell-focus
test-shell-focus: tools-ensure ## Run the shellspec unit test suite for Describe/Examples preceding with an f
	@$(call log_c, $(_DOCKER_DEV_TOOLS_RUN),bash shellspec --focus tests/shell)
	@$(_DOCKER_DEV_TOOLS_RUN) shellspec --focus tests/shell
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: coverage-python
coverage-python: tools-ensure ## Run Python tests with HTML coverage
	@rm -rf var/coverage/python
	@$(call log_c, $(_DOCKER_DEV_TOOLS_RUN),cd dev-tools && pytest -c pyproject.toml --cov --cov-report=html ../tests/python)
	@$(_DOCKER_DEV_TOOLS_RUN) bash -c 'cd dev-tools && pytest -c pyproject.toml --cov --cov-report=html ../tests/python'
	@$(MAKE) --no-print-directory -C templates $@

.PHONY: coverage-shell
coverage-shell: tools-ensure ## Run shellspec with kcov coverage for bin/ and lib/
	@rm -rf var/coverage/shell && mkdir -p var/coverage/shell
	@$(call log_c, $(_DOCKER_DEV_TOOLS_RUN),shellspec --kcov tests/shell)
	$(_DOCKER_DEV_TOOLS_RUN) shellspec --kcov tests/shell
	@$(MAKE) --no-print-directory -C templates $@

##@ ── Help ────────────────────────────────────────────────────────────────────

.PHONY: help
help: ## Show available make targets
	@awk 'BEGIN {FS = ":.*?## "}; \
		/^##@ / { s = substr($$0, 5); gsub(/─/, "", s); gsub(/^[[:space:]]+|[[:space:]]+$$/, "", s); printf "\n\033[1;33m%s\033[0m\n", s }; \
		/^[a-zA-Z_-]+:.*?## / { printf "  \033[36m%-25s\033[0m %s\n", $$1, $$2 }' \
		$(MAKEFILE_LIST)
