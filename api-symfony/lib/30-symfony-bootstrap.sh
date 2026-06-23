#!/usr/bin/env bash
set -euo pipefail

# ─── Guard ────────────────────────────────────────────────────────────────────

[[ "$( type -t symfony::bootstrap::main || true )" != 'function' ]] || return 0

# ─── Functions ────────────────────────────────────────────────────────────────

#--------------------------------------------------
# Function:
#   symfony::bootstrap::docker_compose_run <install-dir> [OPTIONS]
#
# Description:
#   Run a command inside the app Docker container using docker
#   compose run. Must be called from the installation directory.
#   Automatically includes .env and .env.local when present.
#
# Arguments:
#   <install-dir> location of the installation
#   See docker compose run for arguments list
#
# Returns:
#   0 when the command succeeds
#   1 when not invoked from the installation directory
#
# Outputs:
#   Writes error messages to stdout
#   Passes through the container command output
#
# Globals:
#   N/A
#
# Side Effects:
#   Runs an ephemeral Docker container (removed after execution)
#
# Example:
#   symfony::bootstrap::docker_compose_run ~/my-new-project composer install
#--------------------------------------------------
symfony::bootstrap::docker_compose_run() {
    local -a compose_args
    local env_file
    local -i exit_status
    local group_id
    local install_dir
    local user_id

    install_dir="${1}"
    shift
    pushd "${install_dir}" >/dev/null

    compose_args=()
    for env_file in .env .env.local
    do
        if [[ -f "ops/docker/${env_file}" ]]
        then
            compose_args+=(--env-file "ops/docker/${env_file}")
        fi
    done

    # make sure we're in install folder
    if [[ ! -f ops/docker/compose.yaml ]]
    then
        printf 'missing file ops/docker/compose.yaml\n' >&2

        popd >/dev/null

        return 1
    fi

    compose_args+=(-f ops/docker/compose.yaml)

    user_id="$(id -u)"
    group_id="$(id -g)"
    exit_status=0
    HOST_UID="${user_id}" HOST_GID="${group_id}" docker compose "${compose_args[@]}" run --no-deps --rm -T app "$@" || exit_status=$?

    popd >/dev/null

    return "${exit_status}"
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::docker_compose_run

#--------------------------------------------------
# Function:
#   symfony::bootstrap::create_project <install-dir>
#
# Description:
#   Create a new Symfony skeleton project inside a scaffold/
#   subdirectory of the installation directory using Composer
#   inside the Docker container.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the Symfony skeleton is created successfully
#   E_COMPOSER_SKELETON when composer create-project fails
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_COMPOSER_SKELETON (read)
#
# Side Effects:
#   Creates a scaffold/ directory with a Symfony skeleton inside
#   the installation directory
#
# Example:
#   symfony::bootstrap::create_project ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::create_project() {
    local -a command_args
    local install_dir
    local output

    output::print_pending 'creating symfony skeleton'

    install_dir="$1"
    command_args=()
    command_args+=(composer create-project symfony/skeleton scaffold)
    command_args+=(--prefer-dist --no-interaction)

    if ! output="$(symfony::bootstrap::docker_compose_run "${install_dir}" "${command_args[@]}" 2>&1)"
    then
        output::print_error 'symfony skeleton installation' \
            'composer create-project failed' \
            "${output}"

        return "${E_COMPOSER_SKELETON}"
    fi

    output::print_success 'symfony skeleton installed'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::create_project

#--------------------------------------------------
# Function:
#   symfony::bootstrap::set_php_constraint <install-dir>
#
# Description:
#   Detect the major.minor PHP version running inside the Docker
#   container and add a php:>=X.Y constraint via composer require
#   so the scaffold project documents its minimum PHP requirement.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the constraint is added successfully
#   E_PHP_VERSION when php -v fails, the version cannot be parsed,
#                 or the composer require command fails
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_PHP_VERSION (read)
#
# Side Effects:
#   Adds php:>=X.Y to the require section of scaffold/composer.json
#
# Example:
#   symfony::bootstrap::set_php_constraint ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::set_php_constraint() {
    local -a command_args
    local install_dir
    local output
    local php_version_constraint

    output::print_pending 'detecting PHP version'

    install_dir="$1"

    if ! output="$(symfony::bootstrap::docker_compose_run "${install_dir}" php -v 2>&1)"
    then
        output::print_error 'detecting PHP version' \
            'failed to run php -v inside the container' \
            "${output}"

        return "${E_PHP_VERSION}"
    fi

    if [[ "${output}" =~ PHP[[:space:]]([0-9]+)\.([0-9]+) ]]
    then
        php_version_constraint="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}"
    else
        output::print_error 'detecting PHP version' \
            'unable to parse PHP version from php -v output' \
            "${output}"

        return "${E_PHP_VERSION}"
    fi

    command_args=()
    command_args+=('composer' '--working-dir=/app/scaffold')
    command_args+=('require' '--no-update' '--no-interaction' "php:>=${php_version_constraint}")

    if ! output="$(symfony::bootstrap::docker_compose_run "${install_dir}" "${command_args[@]}" 2>&1)"
    then
        output::print_error 'adding PHP version constraint' \
            "$ composer require php:>=${php_version_constraint}" \
            "${output}"

        return "${E_PHP_VERSION}"
    fi

    output::print_success "PHP constraint set to >=${php_version_constraint}"
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::set_php_constraint

#--------------------------------------------------
# Function:
#   symfony::bootstrap::set_extension_constraints <install-dir>
#
# Description:
#   Add ext-mbstring:* to the require section of scaffold/composer.json
#   via composer require so the scaffold project documents its PHP
#   extension requirements.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the constraint is added successfully
#   E_EXTENSION_CONSTRAINT when the composer require command fails
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_EXTENSION_CONSTRAINT (read)
#
# Side Effects:
#   Adds ext-mbstring:* to the require section of scaffold/composer.json
#
# Example:
#   symfony::bootstrap::set_extension_constraints ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::set_extension_constraints() {
    local -a command_args
    local install_dir
    local output

    output::print_pending 'adding PHP extension constraints'

    install_dir="$1"
    command_args=()
    command_args+=('composer' '--working-dir=/app/scaffold')
    command_args+=('require' '--no-update' '--no-interaction' 'ext-mbstring:*')

    if ! output="$(symfony::bootstrap::docker_compose_run "${install_dir}" "${command_args[@]}" 2>&1)"
    then
        output::print_error 'adding PHP extension constraints' \
            '$ composer require ext-mbstring:*' \
            "${output}"

        return "${E_EXTENSION_CONSTRAINT}"
    fi

    output::print_success 'PHP extension constraints added'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::set_extension_constraints

#--------------------------------------------------
# Function:
#   symfony::bootstrap::customize_composer <install-dir>
#
# Description:
#   Updates scaffold/composer.json in one go to include all the the changes
#   we want during install and after.
#   Adds the following capabilities to scaffold/composer.json
#     - sets config.sort-packages to true
#     - sorts config.allow-plugins, extra.symfony, extra and scripts entries
#     - adds infection and phpstan plugins
#     - adds scripts
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the plugin is allowed successfully
#   E_COMPOSER_CUSTOMIZATION when the jq command fails
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_COMPOSER_CUSTOMIZATION (read)
#   PROJECT_ROOT             (read)
#
# Side Effects:
#   Edits scaffold/composer.json
#
# Example:
#   symfony::bootstrap::customize_composer ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::customize_composer() {
    local composer_file
    local filter_file
    local install_dir
    local output
    local tmp_file

    output::print_pending 'customizing composer.json'

    composer_file="$1/scaffold/composer.json"

    filter_file="${PROJECT_ROOT}/lib/update-composer-file.jq"

    tmp_file="$(mktemp -t symfony-bootstrap.XXXXXXXXXX)"

    if ! output="$(jq --indent 4 --from-file "${filter_file}" "${composer_file}" 2>&1 >"${tmp_file}")"
    then
        output::print_error 'customizing composer.json' \
            'jq script failed. check bellow for output error' \
            "${output}"

        printf -- '\n\n\n'
        printf -- 'jq filter used on composer.json:\n'
        printf -- '--------------------------------\n'
        cat "${filter_file}"

        rm -f "${tmp_file}"

        return "${E_COMPOSER_CUSTOMIZATION}"
    fi

    mv "${tmp_file}" "${composer_file}"

    output::print_success 'composer.json customized'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::customize_composer

#--------------------------------------------------
# Function:
#   symfony::bootstrap::install_packages <install-dir>
#
# Description:
#   Install production Composer packages into the scaffold project
#   via docker compose run. Installs the Lexik JWT authentication
#   bundle, the Nelmio API documentation bundle, the Nelmio CORS
#   bundle, the Symfony Messenger component, the Symfony Monolog
#   bundle, the Symfony ORM pack, the Symfony Security bundle,
#   the Symfony Serializer pack, the Symfony Uid component and
#   the Symfony Validator component.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when all packages are installed successfully
#   E_COMPOSER_REQUIRE when composer require fails
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_COMPOSER_REQUIRE (read)
#
# Side Effects:
#   Modifies scaffold/composer.json and scaffold/composer.lock
#   Installs packages into scaffold/vendor/
#
# Example:
#   symfony::bootstrap::install_packages ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::install_packages() {
    local -a command_args
    local install_dir
    local output

    output::print_pending 'installing main packages'

    install_dir="$1"
    command_args=()
    command_args+=('composer' '--working-dir=/app/scaffold')
    command_args+=('require' '--no-interaction')
    # packages list
    command_args+=('lexik/jwt-authentication-bundle')
    command_args+=('nelmio/api-doc-bundle')
    command_args+=('nelmio/cors-bundle')
    command_args+=('sentry/sentry-symfony')
    command_args+=('symfony/messenger')
    command_args+=('symfony/monolog-bundle')
    command_args+=('symfony/orm-pack')
    command_args+=('symfony/rate-limiter')
    command_args+=('symfony/security-bundle')
    command_args+=('symfony/serializer-pack')
    command_args+=('symfony/uid')
    command_args+=('symfony/validator')

    if ! output="$(symfony::bootstrap::docker_compose_run "${install_dir}" "${command_args[@]}" 2>&1)"
    then
        output::print_error 'installing main packages' \
            'unable to install packages. Check output below' \
            "${output}"

        return "${E_COMPOSER_REQUIRE}"
    fi

    output::print_success 'main composer packages installed'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::install_packages

#--------------------------------------------------
# Function:
#   symfony::bootstrap::patch_framework_config <install-dir>
#
# Description:
#   Append a when@dev block to scaffold/config/packages/framework.yaml
#   that enables the assets component in the dev environment. This is
#   required so that cache:clear can run successfully after dev
#   packages are installed.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 always
#
# Outputs:
#   Writes a success message to stdout
#
# Globals:
#   N/A
#
# Side Effects:
#   Appends when@dev.framework.assets: true to
#   scaffold/config/packages/framework.yaml
#
# Example:
#   symfony::bootstrap::patch_framework_config ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::patch_framework_config() {
    local install_dir

    output::print_pending 'enable assets in dev'

    mkdir -p "${1}/scaffold/config/packages"
    printf 'when@dev:\n  framework:\n    assets: true\n' > "${1}/scaffold/config/packages/assets.yaml"

    output::print_success 'symfony/asset enabled in dev'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::patch_framework_config

#--------------------------------------------------
# Function:
#   symfony::bootstrap::install_dev_packages <install-dir>
#
# Description:
#   Install development Composer packages into the scaffold project
#   via docker compose run. Adds the Deptrac dependency analyzer,
#   the PHP-CS-Fixer coding standards fixer, the Infection mutation
#   testing framework, the PHPStan static analyzer with its
#   Doctrine, PHPUnit, strict-rules and Symfony extensions, the
#   Symfony test pack (PHPUnit), and the Symfony asset component
#   together with the Symfony Twig bundle required by the Nelmio
#   API documentation bundle UI.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when all dev packages are installed successfully
#   E_COMPOSER_REQUIRE_DEV when composer require fails
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_COMPOSER_REQUIRE_DEV (read)
#
# Side Effects:
#   Modifies scaffold/composer.json and scaffold/composer.lock
#   Installs dev packages into scaffold/vendor/
#
# Example:
#   symfony::bootstrap::install_dev_packages ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::install_dev_packages() {
    local -a command_args
    local install_dir
    local output

    output::print_pending 'installing dev packages'

    install_dir="$1"
    command_args=()
    command_args+=('composer' '--working-dir=/app/scaffold')
    command_args+=('require' '--dev' '--no-interaction')
    # packages list
    command_args+=('deptrac/deptrac')
    command_args+=('doctrine/doctrine-fixtures-bundle')
    command_args+=('friendsofphp/php-cs-fixer')
    command_args+=('infection/infection')
    command_args+=('phpstan/extension-installer')
    command_args+=('phpstan/phpstan')
    command_args+=('phpstan/phpstan-doctrine')
    command_args+=('phpstan/phpstan-phpunit')
    command_args+=('phpstan/phpstan-strict-rules')
    command_args+=('phpstan/phpstan-symfony')
    command_args+=('symfony/test-pack')
    command_args+=('symfony/asset') # required to use Swagger UI with nelmio
    command_args+=('symfony/twig-bundle') # required to use Swagger UI with nelmio

    if ! output="$(symfony::bootstrap::docker_compose_run "${install_dir}" "${command_args[@]}" 2>&1)"
    then
        output::print_error 'installing dev packages' \
            'unable to install packages. Check output below' \
            "${output}"

        return "${E_COMPOSER_REQUIRE_DEV}"
    fi

    output::print_success 'dev composer packages installed'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::install_dev_packages

#--------------------------------------------------
# Function:
#   symfony::bootstrap::format_composer_keys <install-dir>
#
# Description:
#   Format entries in composer.json
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when all dev packages are installed successfully
#   E_FORMAT_COMPOSER_KEYS when it fails to add scripts
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_FORMAT_COMPOSER_KEYS (read)
#   PROJECT_ROOT           (read)
#
# Side Effects:
#   Modifies scaffold/composer.json and scaffold/composer.lock
#   Installs dev packages into scaffold/vendor/
#
# Example:
#   symfony::bootstrap::format_composer_keys ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::format_composer_keys() {
    local -a command_args
    local composer_path
    local composer_path_local
    local group_id
    local image
    local output
    local user_id

    output::print_pending 'formatting composer.json'

    pushd "${PROJECT_ROOT}" >/dev/null

    # Need to copy composer.json in the same path as bin/format_composer_keys.py
    # otherwise it won't be reachable from within docker
    composer_path="${1}/scaffold/composer.json"
    if [[ ! -f "${composer_path}" ]]
    then
        output::print_error 'formatting composer.json' \
            "${composer_path} file not found. composer create-project did not create it?"

        popd >/dev/null

        return "${E_FORMAT_COMPOSER_KEYS}"
    fi

    composer_path_local='lib/composer.json.tmp'
    cp "${composer_path}" "${composer_path_local}"

    command_args=()
    command_args+=(python3 lib/format_composer_keys.py)
    command_args+=("${composer_path_local}")

    image="$(docker::dev_tools::image_name)"
    user_id="$(id -u)"
    group_id="$(id -g)"

    if ! output="$(docker run --rm -t -v "${PROJECT_ROOT}:/work" -w /work --user "${user_id}:${group_id}" "${image}" "${command_args[@]}" 2>&1)"
    then
        output::print_error 'formatting composer.json' \
            "\$ [docker] python3 lib/format_composer_keys.py ${composer_path}" "${output}"
        rm "${composer_path_local}"

        popd >/dev/null

        return "${E_FORMAT_COMPOSER_KEYS}"
    fi

    mv "${composer_path_local}" "${composer_path}"

    popd >/dev/null
    output::print_success 'composer.json formatted'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::format_composer_keys

#--------------------------------------------------
# Function:
#   symfony::bootstrap::patch_bundle_config <install-dir>
#
# Description:
#   Set the TwigBundle class to only be available in dev environment
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 always
#
# Outputs:
#   Writes a success message to stdout
#
# Globals:
#   N/A
#
# Side Effects:
#   Replace all with dev in scaffold/config/bundles.php
#
# Example:
#   symfony::bootstrap::patch_bundle_config ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::patch_bundle_config() {
    local bundles_php_file
    local tmp_file

    output::print_pending 'patching bundles config'

    bundles_php_file="${1}/scaffold/config/bundles.php"
    tmp_file="$(mktemp -t symfony-bootstrap.XXXXXXXXXX)"

    sed '/TwigBundle::class/s/all/dev/' "${bundles_php_file}" > "${tmp_file}"

    mv "${tmp_file}" "${bundles_php_file}"

    output::print_success 'bundles config patched'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::patch_bundle_config

#--------------------------------------------------
# Function:
#   symfony::bootstrap::disable_flex_contrib <install-dir>
#
# Description:
#   Disable the extra.symfony.allow-contrib setting from
#   scaffold/composer.json after all packages are installed so the
#   final project does not keep contrib recipes enabled permanently.
#   This is the default config for Symfony projects. Developers must opt-in.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the configuration is removed successfully
#   E_DISABLE_FLEX_CONTRIB when edit of the composer.json fails
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_DISABLE_FLEX_CONTRIB (read)
#
# Side Effects:
#   Removes extra.symfony.allow-contrib from scaffold/composer.json
#
# Example:
#   symfony::bootstrap::disable_flex_contrib ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::disable_flex_contrib() {
    local composer_file
    local install_dir
    local output
    local tmp_file

    output::print_pending 'disabling flex contrib recipes'

    composer_file="${1}/scaffold/composer.json"

    tmp_file="$(mktemp -t symfony-bootstrap.XXXXXXXXXX)"

    if ! output="$(jq --indent 4 '.extra.symfony."allow-contrib" = false' "${composer_file}" 2>&1 >"${tmp_file}")"
    then
        output::print_error 'disabling flex contrib recipes' \
            'unable to set extra.symfony.allow-contrib to false in composer.json; check bellow for output error' \
            "${output}"

        rm -f "${tmp_file}"

        return "${E_DISABLE_FLEX_CONTRIB}"
    fi

    mv "${tmp_file}" "${composer_file}"

    output::print_success 'flex contrib recipes disabled'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::disable_flex_contrib

#--------------------------------------------------
# Function:
#   symfony::bootstrap::bump_packages_versions <install-dir>
#
# Description:
#   Bump packages versions and ensure composer.lock is up-to-date with the
#   latest changes we applied.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the configuration is removed successfully
#   E_BUMP_PACKAGES when the composer config --unset command fails
#
# Outputs:
#   Writes progress and error messages to stdout
#
# Globals:
#   E_BUMP_PACKAGES (read)
#
# Side Effects:
#   Removes extra.symfony.allow-contrib from scaffold/composer.json
#
# Example:
#   symfony::bootstrap::bump_packages_versions ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::bump_packages_versions() {
    local install_dir
    local output

    output::print_pending 'bump packages versions'
    install_dir="${1}"

    if ! output="$(symfony::bootstrap::docker_compose_run "${install_dir}" composer --working-dir=/app/scaffold update 2>&1)"
    then
        output::print_error 'bump packages versions' \
            '$ composer update # failed' \
            "${output}"

        return "${E_BUMP_PACKAGES}"
    fi

    output::print_success 'packages bumped to latest patch version'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::bump_packages_versions

#--------------------------------------------------
# Function:
#   symfony::bootstrap::remove_composer_files <install-dir>
#
# Description:
#   Remove the placeholder composer.json, composer.lock and vendor
#   directory from the installation directory to prepare it for a
#   fresh Symfony install via Composer inside Docker.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 Always
#
# Outputs:
#   Writes a success message to stdout
#
# Globals:
#   N/A
#
# Side Effects:
#   Removes composer.json, composer.lock and vendor/ from the
#   installation directory
#
# Example:
#   symfony::bootstrap::remove_composer_files ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::remove_composer_files() {
    local install_dir

    install_dir="$1"

    pushd "${install_dir}" >/dev/null

    rm -rf composer.json \
           composer.lock \
           vendor

    popd >/dev/null

    output::print_success 'directory prepared for symfony install'
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::remove_composer_files

#--------------------------------------------------
# Function:
#   symfony::bootstrap::main <install-dir>
#
# Description:
#   Orchestrate the Symfony bootstrap phase by installing the
#   Symfony skeleton, setting its PHP version constraint,
#   customizing its composer.json, installing the production
#   packages, enabling the assets component in dev so cache:clear
#   succeeds after dev packages are installed, installing the
#   development packages, formatting its composer.json keys,
#   restricting the Twig bundle to dev only, disabling the Flex
#   contrib recipes, bumping the package versions and removing the
#   placeholder composer files inside the installation directory.
#
# Arguments:
#   <install-dir>  The directory where the project is installed
#
# Returns:
#   0 when the bootstrap completes successfully
#   E_COMPOSER_SKELETON when the Symfony skeleton install fails
#   E_PHP_VERSION when PHP version detection or constraint config fails
#   E_EXTENSION_CONSTRAINT when extension constraint config fails
#   E_COMPOSER_CUSTOMIZATION when customization of composer.json fails
#   E_COMPOSER_REQUIRE when production package install fails
#   E_COMPOSER_REQUIRE_DEV when dev package install fails
#   E_FORMAT_COMPOSER_KEYS when formatting of composer.json fails
#   E_DISABLE_FLEX_CONTRIB when disabling Flex contrib recipes fails
#   E_BUMP_PACKAGES when bumping package versions fails
#
# Outputs:
#   Writes progress and success messages to stdout
#
# Globals:
#   E_BUMP_PACKAGES          (read)
#   E_COMPOSER_CUSTOMIZATION (read)
#   E_COMPOSER_REQUIRE       (read)
#   E_COMPOSER_REQUIRE_DEV   (read)
#   E_COMPOSER_SKELETON      (read)
#   E_DISABLE_FLEX_CONTRIB   (read)
#   E_EXTENSION_CONSTRAINT   (read)
#   E_FORMAT_COMPOSER_KEYS   (read)
#   E_PHP_VERSION            (read)
#
# Side Effects:
#   Creates scaffold/ with a Symfony skeleton inside the
#   installation directory
#   Adds php:>=X.Y to the require section of scaffold/composer.json
#   Adds ext-mbstring:* to the require section of scaffold/composer.json
#   Customizes scaffold/composer.json
#   Installs packages into scaffold/vendor/
#   Adds scaffold/config/packages/assets.yaml enabling assets in dev
#   Installs dev packages into scaffold/vendor/
#   Formats the keys of scaffold/composer.json
#   Restricts the Twig bundle to dev in scaffold/config/bundles.php
#   Disables Flex contrib recipes in scaffold/composer.json
#   Bumps installed packages to their latest patch version
#   Removes composer.json, composer.lock and vendor/ from the
#   installation directory
#
# Example:
#   symfony::bootstrap::main ~/my-new-project
#--------------------------------------------------
symfony::bootstrap::main() {
    local -i exit_status
    local install_dir

    output::print_stage '📦' 'Installing Symfony and dependencies'

    install_dir="$1"

    symfony::bootstrap::create_project "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::set_php_constraint "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::set_extension_constraints "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::customize_composer "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::install_packages "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::patch_framework_config "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::install_dev_packages "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::format_composer_keys "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::patch_bundle_config "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::disable_flex_contrib "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::bump_packages_versions "${install_dir}"
    exit_status=$?
    [[ "${exit_status}" -eq 0 ]] || return "${exit_status}"

    symfony::bootstrap::remove_composer_files "${install_dir}"
}
[[ -v TEST_FLAG ]] || readonly -f symfony::bootstrap::main


# ─── Constants / globals ──────────────────────────────────────────────────────

if [[ -z "${PROJECT_ROOT:-}" ]]
then
    PROJECT_ROOT=
    PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

    [[ -v TEST_FLAG ]] || readonly PROJECT_ROOT
fi

# ─── Imports ──────────────────────────────────────────────────────────────────

# shellcheck source=docker.sh
source "${PROJECT_ROOT}/lib/docker.sh"
# shellcheck source=exit-codes.sh
source "${PROJECT_ROOT}/lib/exit-codes.sh"
# shellcheck source=output.sh
source "${PROJECT_ROOT}/lib/output.sh"
