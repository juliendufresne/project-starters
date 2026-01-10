-include ops/docker/.env
-include ops/docker/.env.local
export DEV_IMAGE

DEV_IMAGE ?= dev-tools

_D := \033[2m
_R := \033[0m
log = printf "$(_D)  $$ %s$(_R)\n" "$(1)"

.DEFAULT_GOAL := help

##@ ── Project setup ───────────────────────────────────────────────────────────

.PHONY: clean
clean: ## Remove all generated files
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

##@ ── Help ────────────────────────────────────────────────────────────────────

.PHONY: help
help: ## Show available make targets
	@awk 'BEGIN {FS = ":.*?## "}; \
		/^##@ / { s = substr($$0, 5); gsub(/─/, "", s); gsub(/^[[:space:]]+|[[:space:]]+$$/, "", s); printf "\n\033[1;33m%s\033[0m\n", s }; \
		/^[a-zA-Z_-]+:.*?## / { printf "  \033[36m%-25s\033[0m %s\n", $$1, $$2 }' \
		$(MAKEFILE_LIST)
