Describe 'lib/30-symfony-bootstrap.sh'
    TEST_FLAG=true
    Include lib/30-symfony-bootstrap.sh

    # ==========================================================================
    # symfony::bootstrap::docker_compose_run
    # ==========================================================================
    Describe 'symfony::bootstrap::docker_compose_run'

        It 'fails when not in the installation directory'
            wrapper::symfony::bootstrap::docker_compose_run() {
                local dir
                local exit_status

                dir="$(mktemp -d -t shellcheck-symfony-bootstrap.XXXXXXXXXX)"
                symfony::bootstrap::docker_compose_run "${dir}"
                exit_status=$?

                rmdir "${dir}"

                return "${exit_status}"
            }

            When call wrapper::symfony::bootstrap::docker_compose_run
            The status should equal 1
            The stdout should be blank
            The stderr should equal 'missing file ops/docker/compose.yaml'
        End

        It 'succeeds when in the installation directory'
            wrapper::symfony::bootstrap::docker_compose_run() {
                local dir
                local exit_status

                docker() { :; }
                dir="$(mktemp -d -t shellcheck-symfony-bootstrap.XXXXXXXXXX)"
                mkdir -p "${dir}/ops/docker"
                touch "${dir}/ops/docker/compose.yaml" "${dir}/.env"
                symfony::bootstrap::docker_compose_run "${dir}"
                exit_status=$?
                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::symfony::bootstrap::docker_compose_run
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        It 'uses .env.local file when available'
            docker() {
                while [[ $# -gt 0 ]]
                do
                    if [[ "$1" == '--env-file' && $# -gt 1 && $2 == 'ops/docker/.env.local' ]]
                    then
                        return 0
                    fi
                    shift
                done
                return 1
            }

            wrapper::symfony::bootstrap::docker_compose_run() {
                local dir
                local exit_status

                dir="$(mktemp -d -t shellcheck-symfony-bootstrap.XXXXXXXXXX)"
                mkdir -p "${dir}/ops/docker"
                touch "${dir}/ops/docker/compose.yaml" "${dir}/ops/docker/.env" "${dir}/ops/docker/.env.local"
                cd "${dir}" || return $?
                symfony::bootstrap::docker_compose_run "${dir}"
                exit_status=$?
                cd - > /dev/null || return $?
                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::symfony::bootstrap::docker_compose_run
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::create_project
    # ==========================================================================
    Describe 'symfony::bootstrap::create_project'

        It 'shows a successful message when composer create project succeed'
            symfony::bootstrap::docker_compose_run() { :; }

            When call symfony::bootstrap::create_project /tmp
            The status should be success
            The stdout should include 'symfony skeleton installed'
            The stderr should be blank
        End

        It 'fails when symfony::bootstrap::docker_compose_run fails'
            symfony::bootstrap::docker_compose_run() { return 1; }

            When call symfony::bootstrap::create_project /tmp
            The status should equal "${E_COMPOSER_SKELETON}"
            The stdout should include 'symfony skeleton installation'
            The stdout should include 'composer create-project failed'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::set_php_constraint
    # ==========================================================================
    Describe 'symfony::bootstrap::set_php_constraint'

        It 'shows a successful message when PHP constraint is detected and added'
            symfony::bootstrap::docker_compose_run() {
                if [[ "$2" == 'php' ]]
                then
                    printf 'PHP 8.2.5 (cli) (built: Jan  1 2024)\n'
                fi
                return 0
            }

            When call symfony::bootstrap::set_php_constraint /tmp
            The status should be success
            The stdout should include 'PHP constraint set to >=8.2'
            The stderr should be blank
        End

        It 'fails when docker_compose_run fails running php -v'
            symfony::bootstrap::docker_compose_run() {
                printf 'container error\n'
                return 1
            }

            When call symfony::bootstrap::set_php_constraint /tmp
            The status should equal "${E_PHP_VERSION}"
            The stdout should include 'detecting PHP version'
            The stdout should include 'failed to run php -v inside the container'
            The stdout should include 'container error'
            The stderr should be blank
        End

        It 'fails when PHP version cannot be parsed from php -v output'
            symfony::bootstrap::docker_compose_run() {
                if [[ "$1" == 'php' ]]
                then
                    printf 'unexpected output without a version\n'
                fi

                return 0
            }

            When call symfony::bootstrap::set_php_constraint /tmp
            The status should equal "${E_PHP_VERSION}"
            The stdout should include 'detecting PHP version'
            The stdout should include 'unable to parse PHP version from php -v output'
            The stderr should be blank
        End

        It 'fails when composer require php constraint fails'
            symfony::bootstrap::docker_compose_run() {
                if [[ "${2}" == 'php' ]]
                then
                    printf 'PHP 8.2.5 (cli)\n'

                    return 0
                fi

                printf 'composer require error\n'

                return 1
            }

            When call symfony::bootstrap::set_php_constraint /tmp
            The status should equal "${E_PHP_VERSION}"
            The stdout should include 'adding PHP version constraint'
            The stdout should include 'composer require php:>=8.2'
            The stdout should include 'composer require error'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::set_extension_constraints
    # ==========================================================================
    Describe 'symfony::bootstrap::set_extension_constraints'

        It 'shows a successful message when extension constraints are added'
            symfony::bootstrap::docker_compose_run() { :; }

            When call symfony::bootstrap::set_extension_constraints /tmp
            The status should be success
            The stdout should include 'PHP extension constraints added'
            The stderr should be blank
        End

        It 'fails when symfony::bootstrap::docker_compose_run fails'
            symfony::bootstrap::docker_compose_run() { printf 'composer require error\n'; return 1; }

            When call symfony::bootstrap::set_extension_constraints /tmp
            The status should equal "${E_EXTENSION_CONSTRAINT}"
            The stdout should include 'adding PHP extension constraints'
            The stdout should include '$ composer require ext-mbstring:*'
            The stdout should include 'composer require error'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::customize_composer
    # ==========================================================================
    Describe 'symfony::bootstrap::customize_composer'

        It 'returns E_COMPOSER_CUSTOMIZATION when it fails'
            jq() { return 1; }

            When call symfony::bootstrap::customize_composer /tmp
            The status should equal "${E_COMPOSER_CUSTOMIZATION}"
            The stdout should include 'customizing composer.json'
            The stdout should include 'jq script failed. check bellow for output error'
            The stdout should include 'jq filter used on composer.json:'
            The stdout should include '.config //= {}'
            The stderr should be blank
        End

        It 'updates composer.json'
            input_content() {
                cat <<- 'EOF'
					{
					    "type": "project",
					    "license": "proprietary",
					    "minimum-stability": "stable",
					    "prefer-stable": true,
					    "require": {
					        "php": ">=8.4",
					        "ext-ctype": "*",
					        "ext-iconv": "*",
					        "symfony/console": "8.0.*",
					        "symfony/dotenv": "8.0.*",
					        "symfony/flex": "^2",
					        "symfony/framework-bundle": "8.0.*",
					        "symfony/runtime": "8.0.*",
					        "symfony/yaml": "8.0.*"
					    },
					    "require-dev": {
					    },
					    "config": {
					        "allow-plugins": {
					            "php-http/discovery": true,
					            "symfony/flex": true,
					            "symfony/runtime": true
					        },
					        "bump-after-update": true,
					        "sort-packages": true
					    },
					    "autoload": {
					        "psr-4": {
					            "App\\": "src/"
					        }
					    },
					    "autoload-dev": {
					        "psr-4": {
					            "App\\Tests\\": "tests/"
					        }
					    },
					    "replace": {
					        "symfony/polyfill-ctype": "*",
					        "symfony/polyfill-iconv": "*",
					        "symfony/polyfill-php72": "*",
					        "symfony/polyfill-php73": "*",
					        "symfony/polyfill-php74": "*",
					        "symfony/polyfill-php80": "*",
					        "symfony/polyfill-php81": "*",
					        "symfony/polyfill-php82": "*",
					        "symfony/polyfill-php83": "*",
					        "symfony/polyfill-php84": "*"
					    },
					    "scripts": {
					        "auto-scripts": {
					            "cache:clear": "symfony-cmd",
					            "assets:install %PUBLIC_DIR%": "symfony-cmd"
					        },
					        "post-install-cmd": [
					            "@auto-scripts"
					        ],
					        "post-update-cmd": [
					            "@auto-scripts"
					        ]
					    },
					    "conflict": {
					        "symfony/symfony": "*"
					    },
					    "extra": {
					        "symfony": {
					            "allow-contrib": false,
					            "require": "8.0.*"
					        }
					    }
					}
				EOF
            }

            expected_output_content() {
                cat <<- 'EOF'
					{
					    "type": "project",
					    "license": "proprietary",
					    "minimum-stability": "stable",
					    "prefer-stable": true,
					    "require": {
					        "php": ">=8.4",
					        "ext-ctype": "*",
					        "ext-iconv": "*",
					        "symfony/console": "8.0.*",
					        "symfony/dotenv": "8.0.*",
					        "symfony/flex": "^2",
					        "symfony/framework-bundle": "8.0.*",
					        "symfony/runtime": "8.0.*",
					        "symfony/yaml": "8.0.*"
					    },
					    "require-dev": {},
					    "config": {
					        "allow-plugins": {
					            "infection/extension-installer": true,
					            "php-http/discovery": true,
					            "phpstan/extension-installer": true,
					            "symfony/flex": true,
					            "symfony/runtime": true
					        },
					        "bump-after-update": true,
					        "sort-packages": true
					    },
					    "autoload": {
					        "psr-4": {
					            "App\\": "src/"
					        }
					    },
					    "autoload-dev": {
					        "psr-4": {
					            "App\\Tests\\": "tests/"
					        }
					    },
					    "replace": {
					        "symfony/polyfill-ctype": "*",
					        "symfony/polyfill-iconv": "*",
					        "symfony/polyfill-php72": "*",
					        "symfony/polyfill-php73": "*",
					        "symfony/polyfill-php74": "*",
					        "symfony/polyfill-php80": "*",
					        "symfony/polyfill-php81": "*",
					        "symfony/polyfill-php82": "*",
					        "symfony/polyfill-php83": "*",
					        "symfony/polyfill-php84": "*"
					    },
					    "scripts": {
					        "auto-scripts": {
					            "cache:clear": "symfony-cmd",
					            "assets:install %PUBLIC_DIR%": "symfony-cmd"
					        },
					        "coverage": "@test-unit --coverage-text --show-uncovered-for-coverage-text --coverage-cobertura=var/coverage/php/cobertura.xml --coverage-html=var/coverage/php/html",
					        "deptrac": "deptrac --cache-file=var/cache/.deptrac.cache --config-file=dev-tools/deptrac.yaml",
					        "fix-php": "@php-cs-fixer fix",
					        "infection": "@php -d disable_functions= vendor/bin/infection --configuration=dev-tools/infection.json5",
					        "lint-php": "@php-cs-fixer check --diff --verbose",
					        "php-cs-fixer": "php-cs-fixer --config=./dev-tools/.php-cs-fixer.dist.php",
					        "phpstan": "phpstan --configuration=./dev-tools/phpstan.dist.neon --memory-limit=512M",
					        "phpunit": "phpunit --configuration=dev-tools/phpunit.dist.xml",
					        "post-install-cmd": [
					            "@auto-scripts"
					        ],
					        "post-update-cmd": [
					            "@auto-scripts"
					        ],
					        "test-functional": "@phpunit --testsuite Functional",
					        "test-integration": "@phpunit --testsuite Integration",
					        "test-unit": "@phpunit --testsuite Unit"
					    },
					    "conflict": {
					        "symfony/symfony": "*"
					    },
					    "extra": {
					        "symfony": {
					            "allow-contrib": true,
					            "docker": false,
					            "require": "8.0.*"
					        }
					    }
					}
				EOF
            }

            wrapper::symfony::bootstrap::customize_composer() {
                local dir
                local -i exit_status

                if ! command -v jq &>/dev/null
                then
                    printf 'this test requires jq' >&2

                    return 1
                fi

                dir="$(mktemp -d -t shellcheck-symfony-bootstrap.XXXXXXXXXX)"
                mkdir -p "${dir}/scaffold"
                input_content > "${dir}/scaffold/composer.json"
                expected_output_content > "${dir}/scaffold/composer.expected.json"
                symfony::bootstrap::customize_composer "${dir}"
                exit_status=$?

                if diff -q "${dir}/scaffold/composer.json" "${dir}/scaffold/composer.expected.json" &>/dev/null
                then
                    printf 'matches expected\n'
                else
                    printf 'composer.json does not match expected version\n'
                    diff -u "${dir}/scaffold/composer.json" "${dir}/scaffold/composer.expected.json"
                fi

                rm -r "${dir}"

                return "${exit_status}"
            }

            When call wrapper::symfony::bootstrap::customize_composer
            The status should be success
            The stdout should include 'matches expected'
            The stdout should include 'composer.json customized'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::install_packages
    # ==========================================================================
    Describe 'symfony::bootstrap::install_packages'

        It 'shows a successful message when composer create project succeed'
            symfony::bootstrap::docker_compose_run() { :; }

            When call symfony::bootstrap::install_packages /tmp
            The status should be success
            The stdout should include 'main composer packages installed'
            The stderr should be blank
        End

        It 'fails when symfony::bootstrap::docker_compose_run fails'
            symfony::bootstrap::docker_compose_run() { printf 'error message\n'; return 1; }

            When call symfony::bootstrap::install_packages /tmp
            The status should equal "${E_COMPOSER_REQUIRE}"
            The stdout should include 'installing main packages'
            The stdout should include 'unable to install packages. Check output below'
            The stdout should include 'error message'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::patch_framework_config
    # ==========================================================================
    Describe 'symfony::bootstrap::patch_framework_config'

        It 'shows a successful message when composer create project succeed'
            wrapper::symfony::bootstrap::patch_framework_config() {
                local dir
                local -i exit_status
                local tmp_file

                dir="$(mktemp -d -t shellcheck-symfony-bootstrap.XXXXXXXXXX)"
                tmp_file="${dir}/expected"

                cat > "${tmp_file}" <<- 'EOF'
					when@dev:
					  framework:
					    assets: true
				EOF

                symfony::bootstrap::patch_framework_config "${dir}"

                exit_status=$?

                if ! diff -q "${tmp_file}" "${dir}/scaffold/config/packages/assets.yaml" &>/dev/null
                then
                    printf 'file does not match expected\n'
                    diff -u --color=always --label expected "${tmp_file}" --label actual "${dir}/scaffold/config/packages/assets.yaml"
                fi

                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::symfony::bootstrap::patch_framework_config
            The status should be success
            The stdout should include 'symfony/asset enabled in dev'
            The stdout should not include 'file does not match expected'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::install_dev_packages
    # ==========================================================================
    Describe 'symfony::bootstrap::install_dev_packages'

        It 'shows a successful message when composer create project succeed'
            symfony::bootstrap::docker_compose_run() { :; }

            When call symfony::bootstrap::install_dev_packages /tmp
            The status should be success
            The stdout should include 'dev composer packages installed'
            The stderr should be blank
        End

        It 'fails when symfony::bootstrap::docker_compose_run fails'
            symfony::bootstrap::docker_compose_run() { printf 'error message\n'; return 1; }

            When call symfony::bootstrap::install_dev_packages /tmp
            The status should equal "${E_COMPOSER_REQUIRE_DEV}"
            The stdout should include 'installing dev packages'
            The stdout should include 'unable to install packages. Check output below'
            The stdout should include 'error message'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::format_composer_keys
    # ==========================================================================
    Describe 'symfony::bootstrap::format_composer_keys'

        docker() { printf '%s' "$*"; }

        create_project_composer_json() { touch "${1}/scaffold/composer.json"; }

        wrapper::symfony::bootstrap::format_composer_keys() {
            local dir
            local -i exit_status
            local real_project_root

            real_project_root="${PROJECT_ROOT:-}"
            dir="$(mktemp -d -t shellcheck-symfony-bootstrap.XXXXXXXXXX)"
            PROJECT_ROOT="${dir}"
            # location of the temporary composer.json file (and the python script but not needed in test)
            mkdir -p "${dir}/lib"
            mkdir -p "${dir}/install-dir/scaffold"
            create_project_composer_json "${dir}/install-dir"

            symfony::bootstrap::format_composer_keys "${dir}/install-dir"
            exit_status=$?

            PROJECT_ROOT="${real_project_root}"

            return "${exit_status}"
        }

        It 'shows a success message when the python script succeed'
            When call wrapper::symfony::bootstrap::format_composer_keys
            The status should be success
            The stdout should include 'formatting composer.json'
            The stdout should include 'composer.json formatted'
            The stderr should be blank
        End

        It 'shows an error message when scaffold/composer.json is not found'
            create_project_composer_json() { :; }

            When call wrapper::symfony::bootstrap::format_composer_keys
            The status should equal "${E_FORMAT_COMPOSER_KEYS}"
            The stdout should include 'formatting composer.json'
            The stdout should include 'file not found. composer create-project did not create it?'
            The stderr should be blank
        End

        It 'shows an error message when the python script fails'
            docker() { printf '%s' "$*"; return "${E_FORMAT_COMPOSER_KEYS}"; }

            When call wrapper::symfony::bootstrap::format_composer_keys
            The status should equal "${E_FORMAT_COMPOSER_KEYS}"
            The stdout should include 'formatting composer.json'
            The stdout should include 'python3 lib/format_composer_keys.py'
            The stdout should include 'scaffold/composer.json'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::patch_bundle_config
    # ==========================================================================
    Describe 'symfony::bootstrap::patch_bundle_config'

        It 'edits config/bundles.php and sets twig bundle to dev only'
            wrapper::symfony::bootstrap::patch_bundle_config() {
                local dir
                local -i exit_status

                dir="$(mktemp -d -t shellcheck-symfony-bootstrap.XXXXXXXXXX)"
                mkdir -p "${dir}/scaffold/config"
                cat > "${dir}/scaffold/config/bundles.php" <<- 'EOF'
					<?php

					return [
					    Symfony\Bundle\FrameworkBundle\FrameworkBundle::class => ['all' => true],
					    Nelmio\ApiDocBundle\NelmioApiDocBundle::class => ['all' => true],
					    Symfony\Bundle\MonologBundle\MonologBundle::class => ['all' => true],
					    Doctrine\Bundle\DoctrineBundle\DoctrineBundle::class => ['all' => true],
					    Doctrine\Bundle\MigrationsBundle\DoctrineMigrationsBundle::class => ['all' => true],
					    Doctrine\Bundle\FixturesBundle\DoctrineFixturesBundle::class => ['dev' => true, 'test' => true],
					    Symfony\Bundle\TwigBundle\TwigBundle::class => ['all' => true],
					];
				EOF
                cat > "${dir}/scaffold/config/bundles.php.expected" <<- 'EOF'
					<?php

					return [
					    Symfony\Bundle\FrameworkBundle\FrameworkBundle::class => ['all' => true],
					    Nelmio\ApiDocBundle\NelmioApiDocBundle::class => ['all' => true],
					    Symfony\Bundle\MonologBundle\MonologBundle::class => ['all' => true],
					    Doctrine\Bundle\DoctrineBundle\DoctrineBundle::class => ['all' => true],
					    Doctrine\Bundle\MigrationsBundle\DoctrineMigrationsBundle::class => ['all' => true],
					    Doctrine\Bundle\FixturesBundle\DoctrineFixturesBundle::class => ['dev' => true, 'test' => true],
					    Symfony\Bundle\TwigBundle\TwigBundle::class => ['dev' => true],
					];
				EOF

                symfony::bootstrap::patch_bundle_config "${dir}"
                exit_status=$?

                if diff -q "${dir}/scaffold/config/bundles.php" "${dir}/scaffold/config/bundles.php.expected"
                then
                    printf 'bundles.php file match expected\n'
                else
                    printf 'bundles.php file not edited correctly\n'
                    cat "${dir}/scaffold/config/bundles.php"
                fi
                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::symfony::bootstrap::patch_bundle_config
            The status should be success
            The stdout should include 'bundles.php file match expected'
            The stdout should include 'bundles config patched'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::disable_flex_contrib
    # ==========================================================================
    Describe 'symfony::bootstrap::disable_flex_contrib'
        input_file_content() { :; }
        expected_file_content_result() { :; }

        wrapper::symfony::bootstrap::disable_flex_contrib() {
            local dir
            local -i exit_status

            if ! command -v jq &>/dev/null
            then
                printf 'these tests require jq to be installed\n' >&2

                exit 1
            fi

            dir="$(mktemp -d -t shellcheck-symfony-bootstrap.XXXXXXXXXX)"
            mkdir -p "${dir}/scaffold"
            input_file_content > "${dir}/scaffold/composer.json"
            expected_file_content_result > "${dir}/scaffold/composer.expected.json"

            symfony::bootstrap::disable_flex_contrib "${dir}"
            exit_status=$?

            if [[ "${exit_status}" -eq 0 ]] && ! diff -q "${dir}/scaffold/composer.expected.json" "${dir}/scaffold/composer.json" &>/dev/null
            then
                printf 'composer.json output file differ from expected\n'
                diff -u "${dir}/scaffold/composer.expected.json" "${dir}/scaffold/composer.json" || true
            fi

            rm -rf "${dir}"

            return "${exit_status}"
        }

        It 'shows a successful message when allow-contrib is edited'
            input_file_content() {
                cat <<- 'EOF'
					{
					    "extra": {
					        "symfony": {
					            "allow-contrib": true,
					            "require": "8.0.*"
					        }
					    }
					}
				EOF
            }

            expected_file_content_result() {
                cat <<- 'EOF'
					{
					    "extra": {
					        "symfony": {
					            "allow-contrib": false,
					            "require": "8.0.*"
					        }
					    }
					}
				EOF
            }

            When call wrapper::symfony::bootstrap::disable_flex_contrib
            The status should be success
            The stdout should include 'flex contrib recipes disabled'
            The stderr should be blank
        End

        It 'shows a successful message when allow-contrib is added'
            input_file_content() {
                cat <<- 'EOF'
					{
					    "extra": {
					        "symfony": {
					            "require": "8.0.*"
					        }
					    }
					}
				EOF
            }

            expected_file_content_result() {
                cat <<- 'EOF'
					{
					    "extra": {
					        "symfony": {
					            "allow-contrib": false,
					            "require": "8.0.*"
					        }
					    }
					}
				EOF
            }

            When call wrapper::symfony::bootstrap::disable_flex_contrib
            The status should be success
            The stdout should include 'flex contrib recipes disabled'
            The stderr should be blank
        End

        It 'shows a successful message when allow-contrib is added from an empty extra'
            input_file_content() {
                cat <<- 'EOF'
					{}
				EOF
            }

            expected_file_content_result() {
                cat <<- 'EOF'
					{
					    "extra": {
					        "symfony": {
					            "allow-contrib": false,
					        }
					    }
					}
				EOF
            }

            When call wrapper::symfony::bootstrap::disable_flex_contrib
            The status should be success
            The stdout should include 'flex contrib recipes disabled'
            The stderr should be blank
        End

        It 'fails when symfony::bootstrap::docker_compose_run fails'

            When call symfony::bootstrap::disable_flex_contrib /root/does-not-exist-or-inaccessible
            The status should equal "${E_DISABLE_FLEX_CONTRIB}"
            The stdout should include 'disabling flex contrib recipes'
            The stdout should include 'unable to set extra.symfony.allow-contrib to false in composer.json; check bellow for output error'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::bump_packages_versions
    # ==========================================================================
    Describe 'symfony::bootstrap::bump_packages_versions'
        symfony::bootstrap::docker_compose_run() { :; }

        It 'shows a successful message on success'
            When call symfony::bootstrap::bump_packages_versions /not-used
            The status should be success
            The stdout should include 'packages bumped to latest patch version'
            The stderr should be blank
        End

        It 'returns E_BUMP_PACKAGES when the docker composer command fails'
            symfony::bootstrap::docker_compose_run() { return 99; }

            When call symfony::bootstrap::bump_packages_versions /not-used
            The status should equal "${E_BUMP_PACKAGES}"
            The stdout should include '$ composer update # failed'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::remove_composer_files
    # ==========================================================================
    Describe 'symfony::bootstrap::remove_composer_files'

        It 'removes composer.json, composer.lock and vendor/'
            wrapper::symfony::bootstrap::remove_composer_files() {
                local dir
                local exit_status

                dir="$(mktemp -d -t shellcheck-symfony-bootstrap.XXXXXXXXXX)"
                touch "${dir}/composer.json" "${dir}/composer.lock"
                mkdir -p "${dir}/vendor"

                symfony::bootstrap::remove_composer_files "${dir}"
                exit_status=$?

                [[ ! -f "${dir}/composer.json" ]] && printf 'json gone\n'
                [[ ! -f "${dir}/composer.lock" ]] && printf 'lock gone\n'
                [[ ! -d "${dir}/vendor" ]]        && printf 'vendor gone\n'
                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::symfony::bootstrap::remove_composer_files
            The status should be success
            The stdout should include 'json gone'
            The stdout should include 'lock gone'
            The stdout should include 'vendor gone'
            The stderr should be blank
        End

        It 'outputs a success message'
            wrapper::symfony::bootstrap::remove_composer_files() {
                local dir
                local exit_status

                dir="$(mktemp -d -t shellcheck-symfony-bootstrap.XXXXXXXXXX)"
                touch "${dir}/composer.json" "${dir}/composer.lock"
                symfony::bootstrap::remove_composer_files "${dir}"
                exit_status=$?
                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::symfony::bootstrap::remove_composer_files
            The status should be success
            The stdout should include 'directory prepared for symfony install'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # symfony::bootstrap::main
    # ==========================================================================
    Describe 'symfony::bootstrap::main'

        # stub this function so output can be blank and fail if something is output
        output::print_stage() { :; }
        symfony::bootstrap::create_project() { :; }
        symfony::bootstrap::set_php_constraint() { :; }
        symfony::bootstrap::set_extension_constraints() { :; }
        symfony::bootstrap::customize_composer() { :; }
        symfony::bootstrap::install_packages() { :; }
        symfony::bootstrap::patch_framework_config() { :; }
        symfony::bootstrap::install_dev_packages() { :; }
        symfony::bootstrap::format_composer_keys() { :; }
        symfony::bootstrap::patch_bundle_config() { :; }
        symfony::bootstrap::disable_flex_contrib() { :; }
        symfony::bootstrap::bump_packages_versions() { :; }
        symfony::bootstrap::remove_composer_files() { :; }

        It 'succeeds when every underlying functions succeed'
            When call symfony::bootstrap::main /tmp
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::create_project error code when it fails'
            symfony::bootstrap::create_project() { return "${E_COMPOSER_SKELETON}"; }

            When call symfony::bootstrap::main /tmp
            The status should equal "${E_COMPOSER_SKELETON}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::set_php_constraint error code when it fails'
            symfony::bootstrap::set_php_constraint() { return "${E_PHP_VERSION}"; }

            When call symfony::bootstrap::main /tmp
            The status should equal "${E_PHP_VERSION}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::set_extension_constraints error code when it fails'
            symfony::bootstrap::set_extension_constraints() { return "${E_EXTENSION_CONSTRAINT}"; }

            When call symfony::bootstrap::main /tmp
            The status should equal "${E_EXTENSION_CONSTRAINT}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::customize_composer error code when it fails'
            symfony::bootstrap::customize_composer() { return "${E_COMPOSER_CUSTOMIZATION}"; }

            When call symfony::bootstrap::main /tmp
            The status should equal "${E_COMPOSER_CUSTOMIZATION}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::install_packages error code when it fails'
            symfony::bootstrap::install_packages() { return "${E_COMPOSER_REQUIRE}"; }

            When call symfony::bootstrap::main /tmp
            The status should equal "${E_COMPOSER_REQUIRE}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::patch_framework_config error code when it fails'
            symfony::bootstrap::patch_framework_config() { return 99; }

            When call symfony::bootstrap::main /tmp
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::install_dev_packages error code when it fails'
            symfony::bootstrap::install_dev_packages() { return "${E_COMPOSER_REQUIRE_DEV}"; }

            When call symfony::bootstrap::main /tmp
            The status should equal "${E_COMPOSER_REQUIRE_DEV}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::format_composer_keys error code when it fails'
            symfony::bootstrap::format_composer_keys() { return "${E_FORMAT_COMPOSER_KEYS}"; }

            When call symfony::bootstrap::main /tmp
            The status should equal "${E_FORMAT_COMPOSER_KEYS}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::patch_bundle_config error code when it fails'
            symfony::bootstrap::patch_bundle_config() { return 1; }

            When call symfony::bootstrap::main /tmp
            The status should equal 1
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::disable_flex_contrib error code when it fails'
            symfony::bootstrap::disable_flex_contrib() { return "${E_DISABLE_FLEX_CONTRIB}"; }

            When call symfony::bootstrap::main /tmp
            The status should equal "${E_DISABLE_FLEX_CONTRIB}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails and returns symfony::bootstrap::bump_packages_versions error code when it fails'
            symfony::bootstrap::bump_packages_versions() { return "${E_BUMP_PACKAGES}"; }

            When call symfony::bootstrap::main /tmp
            The status should equal "${E_BUMP_PACKAGES}"
            The stdout should be blank
            The stderr should be blank
        End

    End

End
