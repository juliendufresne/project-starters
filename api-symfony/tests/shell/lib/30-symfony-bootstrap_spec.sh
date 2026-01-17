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
    # symfony::bootstrap::main
    # ==========================================================================
    Describe 'symfony::bootstrap::main'

        # stub this function so output can be blank and fail if something is output
        output::print_stage() { :; }
        symfony::bootstrap::create_project() { :; }
        symfony::bootstrap::set_php_constraint() { :; }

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

    End

End
