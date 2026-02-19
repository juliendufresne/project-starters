#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ -z "${E_SUCCESS:-}" ]] || return 0

# ─── Constants / globals ──────────────────────────────────────────────────────

## cross-executable exit codes

# ordered by the execution sequence
readonly E_SUCCESS=0                   # Success
readonly E_ARGS=2                      # Argument error

export E_SUCCESS
export E_ARGS

## bin/setup specific

readonly E_HELP=100                    # [internal] only used internally because exit makes shellspec fail
# 10-requirements.sh
readonly E_SOFTWARE_REQUIREMENTS=3     # One (or more) software used by this script is not installed
readonly E_DOCKER_DOWN=4               # Docker daemon not running
readonly E_DOMAIN_IN_USE=5             # Domain already in use
readonly E_DEV_TOOLS=6                 # Dev-tools image failed to build
# 20-project-init.sh
readonly E_DIR_NOT_CREATED=7           # Install directory could not be created
readonly E_TEMPLATES_NOT_IMPORTED=8    # Template copy failed
readonly E_DOCKERFILE=9                # Dockerfile customization failed
readonly E_GIT_INIT=10                 # Command git init failed
readonly E_TRAEFIK=11                  # Traefik failed to start
# 30-symfony-bootstrap.sh
readonly E_COMPOSER_SKELETON=12        # Symfony skeleton install failed
readonly E_PHP_VERSION=13              # PHP version detection or constraint config failed
readonly E_EXTENSION_CONSTRAINT=14     # PHP extension constraint config failed
readonly E_COMPOSER_CUSTOMIZATION=15   # Customization of composer.json failed
readonly E_COMPOSER_REQUIRE=16         # Production packages installation failed
readonly E_COMPOSER_REQUIRE_DEV=17     # Development packages installation failed
readonly E_FORMAT_COMPOSER_KEYS=18     # Ordering keys of composer.json according to schema failed
readonly E_DISABLE_FLEX_CONTRIB=19     # Disabling flex community recipes failed
readonly E_BUMP_PACKAGES=20            # Updating composer.json to latest packages patch version failed
# 40-reconcile.sh
readonly E_RECONCILE_CLEANUP=21        # Removing some useless scaffold files and directories fail
readonly E_RECONCILE_DOTENV=22         # Reconciliation of .env file failed
readonly E_RECONCILE_GITIGNORE=23      # Reconciliation of .gitignore file failed
readonly E_RECONCILE_MISSING_FILE=24   # Missing an expected generated file
readonly E_RECONCILE_FILE_DIFFER=25    # Wrong content for a generated file that we want to modify/remove
readonly E_RECONCILE_CONFLICT=26       # Wrong content for a generated file that was not expected to be generated
# bin/setup
readonly E_PROJECT_INSTALL=27          # Project setup script failed

export E_HELP
export E_SOFTWARE_REQUIREMENTS
export E_DOCKER_DOWN
export E_DOMAIN_IN_USE
export E_DEV_TOOLS
export E_DIR_NOT_CREATED
export E_TEMPLATES_NOT_IMPORTED
export E_DOCKERFILE
export E_GIT_INIT
export E_TRAEFIK
export E_COMPOSER_SKELETON
export E_PHP_VERSION
export E_COMPOSER_CUSTOMIZATION
export E_COMPOSER_REQUIRE
export E_COMPOSER_REQUIRE_DEV
export E_FORMAT_COMPOSER_KEYS
export E_DISABLE_FLEX_CONTRIB
export E_BUMP_PACKAGES
export E_EXTENSION_CONSTRAINT
export E_RECONCILE_CLEANUP
export E_RECONCILE_DOTENV
export E_RECONCILE_GITIGNORE
export E_RECONCILE_MISSING_FILE
export E_RECONCILE_FILE_DIFFER
export E_RECONCILE_CONFLICT
export E_PROJECT_INSTALL

## docker-tag-find specific

readonly E_DOCKER_TAG_CACHE_FOLDER=3            # Could not create the cache folder
readonly E_DOCKER_TAG_REPOSITORY_NOT_FOUND=4    # Could not fetch the repository from docker hub

export E_DOCKER_TAG_CACHE_FOLDER
export E_DOCKER_TAG_REPOSITORY_NOT_FOUND
