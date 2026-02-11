#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ -z "${EXIT_CODES_LOADED:-}" ]] || return 0
readonly EXIT_CODES_LOADED=1

# ─── Constants / globals ──────────────────────────────────────────────────────

# db-create exit codes
E_SELECT_ERROR=3 # query to check if database exist failed unexpectedly
E_DB_EXIST=4 # database already exist
E_CREATE_ERROR=5 # query to create database failed unexpectedly

export E_SELECT_ERROR
export E_DB_EXIST
export E_CREATE_ERROR

# install exit codes
E_ARGS=2
E_INSTALL_DOCKER_DOWN=3
E_INSTALL_CUSTOMIZE_DOCKER_ENV=4
E_INSTALL_DOCKER_NOT_INSTALLED=5
E_INSTALL_DOCKER_NOT_RUNNING=6
E_INSTALL_TRAEFIK_CHECK=7
E_INSTALL_TRAEFIK_START=8
E_INSTALL_CERT=9
E_INSTALL_APP_IMAGE=10
E_INSTALL_DEV_TOOLS_IMAGE=11
E_INSTALL_COMPOSER=12
E_INSTALL_JWT_KEYS=13
E_INSTALL_LAUNCH=14
E_INSTALL_DB_CHECK=15
E_INSTALL_DB_CREATE=16
E_INSTALL_DB_ROLES=17
E_INSTALL_DB_MIGRATE=18

export E_ARGS
export E_INSTALL_DOCKER_DOWN
export E_INSTALL_CUSTOMIZE_DOCKER_ENV
export E_INSTALL_DOCKER_NOT_INSTALLED
export E_INSTALL_DOCKER_NOT_RUNNING
export E_INSTALL_TRAEFIK_CHECK
export E_INSTALL_TRAEFIK_START
export E_INSTALL_CERT
export E_INSTALL_APP_IMAGE
export E_INSTALL_DEV_TOOLS_IMAGE
export E_INSTALL_COMPOSER
export E_INSTALL_JWT_KEYS
export E_INSTALL_LAUNCH
export E_INSTALL_DB_CHECK
export E_INSTALL_DB_CREATE
export E_INSTALL_DB_ROLES
export E_INSTALL_DB_MIGRATE
