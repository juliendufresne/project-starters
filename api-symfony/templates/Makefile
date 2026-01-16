-include ops/docker/.env
-include ops/docker/.env.local
export DEV_IMAGE

DEV_IMAGE ?= dev-tools
_TTY := $(shell [ -t 0 ] && printf -- '-t')
_DOCKER_DEV_TOOLS_RUN = docker run --rm $(_TTY) -v "$$(pwd):/work" -w /work --user "$$(id -u):$$(id -g)" $(DEV_IMAGE)

comma := ,

_D := \033[2m
_C := \033[36m
_R := \033[0m
log   = printf "$(_D)  $$ %s$(_R)\n" "$(1)"
# highlights command ($2) run inside docker ($1)
log_c = printf "$(_D)  $$ %s$(_R) $(_C)%s$(_R)\n" "$(1)" "$(2)"

.DEFAULT_GOAL := help

##@ ── Project setup ───────────────────────────────────────────────────────────

.PHONY: clean
clean: ## Remove all generated files
	@for dir in var vendor; do if [ -d "$${dir}" ]; then printf 'Removing %s/ … ' "$${dir}"; rm -rf "$${dir}"; printf 'done\n'; fi; done
	@for file in ops/docker/.env.local; do if [ -f "$${file}" ]; then printf 'Removing %s … ' "$${file}"; rm -f "$${file}"; printf 'done\n'; fi; done

##@ ── Dev toolbox ─────────────────────────────────────────────────────────────

.PHONY: tools-build
tools-build: ## Build the dev toolbox image from ops/docker/dev-tools/Dockerfile
	@$(call log, docker build -t $(DEV_IMAGE) -f ops/docker/dev-tools/Dockerfile .)
	@docker build -t $(DEV_IMAGE) -f ops/docker/dev-tools/Dockerfile .

# Sentinel file recording the last successful dev-tools image build.
# Lives under var/ (gitignored) so Make can compare its mtime against the
# Dockerfile and the optional .env / .env.local overrides.
TOOLS_ENSURE_STAMP := var/.tools-ensure.stamp

# .env files are optional: $(wildcard) drops the ones that do not exist on disk.
TOOLS_ENSURE_DEPS := ops/docker/dev-tools/Dockerfile \
	$(wildcard ops/docker/.env) \
	$(wildcard ops/docker/.env.local)

.PHONY: tools-ensure
tools-ensure: $(TOOLS_ENSURE_STAMP) ## Build the dev toolbox image when it is missing or its inputs changed
	@docker image inspect $(DEV_IMAGE) > /dev/null 2>&1 \
		|| { printf 'Image %s not found — building...\n' "$(DEV_IMAGE)"; \
			$(MAKE) --no-print-directory tools-build; \
			touch $(TOOLS_ENSURE_STAMP); }

$(TOOLS_ENSURE_STAMP): $(TOOLS_ENSURE_DEPS)
	@printf 'Tools image inputs changed — rebuilding %s...\n' "$(DEV_IMAGE)"
	@$(MAKE) --no-print-directory tools-build
	@mkdir -p $(dir $@)
	@touch $@

##@ ── Linters & analysis ──────────────────────────────────────────────────────

.PHONY: lint-prettier
lint-prettier: tools-ensure ## Check formatting with Prettier (YAML, JS)
	@$(call log_c,$(_DOCKER_DEV_TOOLS_RUN),prettier \
		--config dev-tools/prettier.config.cjs \
		--ignore-path dev-tools/.prettierignore \
		--cache --cache-strategy metadata --cache-location=var/cache/.prettier-cache \
		--check "**/*.{yaml$(comma)yml$(comma)js$(comma)cjs}")
	@$(_DOCKER_DEV_TOOLS_RUN) prettier \
		--config dev-tools/prettier.config.cjs \
		--ignore-path dev-tools/.prettierignore \
		--cache --cache-strategy metadata --cache-location=var/cache/.prettier-cache \
		--check "**/*.{yaml,yml,js,cjs}"

.PHONY: fix-prettier
fix-prettier: tools-ensure ## Format files in place with Prettier (YAML, JS)
	@$(call log_c,$(_DOCKER_DEV_TOOLS_RUN),prettier \
		--config dev-tools/prettier.config.cjs \
		--ignore-path dev-tools/.prettierignore \
		--cache --cache-strategy metadata --cache-location=var/cache/.prettier-cache \
		--write "**/*.{yaml$(comma)yml$(comma)js$(comma)cjs}")
	@$(_DOCKER_DEV_TOOLS_RUN) prettier \
		--config dev-tools/prettier.config.cjs \
		--ignore-path dev-tools/.prettierignore \
		--cache --cache-strategy metadata --cache-location=var/cache/.prettier-cache \
		--write "**/*.{yaml,yml,js,cjs}" | grep -v '(unchanged)' || true

##@ ── Help ────────────────────────────────────────────────────────────────────

.PHONY: help
help: ## Show available make targets
	@awk 'BEGIN {FS = ":.*?## "}; \
		/^##@ / { s = substr($$0, 5); gsub(/─/, "", s); gsub(/^[[:space:]]+|[[:space:]]+$$/, "", s); printf "\n\033[1;33m%s\033[0m\n", s }; \
		/^[a-zA-Z_-]+:.*?## / { printf "  \033[36m%-25s\033[0m %s\n", $$1, $$2 }' \
		$(MAKEFILE_LIST)
