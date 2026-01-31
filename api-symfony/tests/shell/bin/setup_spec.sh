Describe 'bin/setup'
    TEST_FLAG=true
    Include bin/setup

    # ==========================================================================
    # setup::main::parse_args
    # ==========================================================================
    Describe 'setup::main::parse_args'

        Describe '<install-dir>'

            It 'fails when not provided'
                When call setup::main::parse_args
                The status should equal "${E_ARGS}"
                The stdout should be blank
                The stderr should include 'missing argument: install directory'
            End

            It 'fails when a second positional argument is given'
                When call setup::main::parse_args /tmp/dir1 /tmp/dir2
                The status should equal "${E_ARGS}"
                The stdout should be blank
                The stderr should include 'unexpected argument: /tmp/dir2'
            End

            It 'fails when the target directory exists and is not empty'
                wrapper::setup::main::parse_args() {
                    local dir
                    local -i exit_status

                    dir="$(mktemp -d -t shellcheck-setup.XXXXXXXXXX)"
                    touch "${dir}/existing_file"
                    setup::main::parse_args "${dir}"
                    exit_status=$?
                    rm -rf "${dir}"

                    return "${exit_status}"
                }

                When call wrapper::setup::main::parse_args
                The status should equal "${E_ARGS}"
                The stdout should be blank
                The stderr should include 'exists and is not empty: provide an empty or non-existent directory'
            End

        End

        Describe '-- (end of options)'

            It 'allows <install-dir> to start with an hyphen'
                When call setup::main::parse_args --domain app.localhost -- -my-install-dir
                The status should be success
                The stdout should be blank
                The stderr should be blank
            End

            It 'allows <install-dir> to be --domain'
                When call setup::main::parse_args --domain app.localhost -- --domain
                The status should be success
                The stdout should be blank
                The stderr should be blank
            End

        End

        Describe '--help'

            output::help() { printf 'shows help\n'; }

            It 'displays the help and exit'
                When call setup::main::parse_args --help
                The status should equal "${E_HELP}"
                The stdout should equal 'shows help'
                The stderr should be blank
            End

            It 'also accepts the short form -h'
                When call setup::main::parse_args -h
                The status should equal "${E_HELP}"
                The stdout should equal 'shows help'
                The stderr should be blank
            End

        End

        Describe '--domain'

            It 'fails when --domain is specified twice'
                When call setup::main::parse_args --domain 'app.localhost' --domain 'other-app.localhost'
                The status should equal "${E_ARGS}"
                The stdout should be blank
                The stderr should include 'you can only specify one domain'
            End

            It 'fails when option is specified with no argument attached'
                When call setup::main::parse_args --domain
                The status should equal "${E_ARGS}"
                The stdout should be blank
                The stderr should include '--domain'
                The stderr should include 'requires a value'
            End

            It 'fails when option is specified with an empty argument attached'
                When call setup::main::parse_args --domain ''
                The status should equal "${E_ARGS}"
                The stdout should be blank
                The stderr should include '--domain'
                The stderr should include 'value cannot be empty'
            End

            It 'fails when option is malformed'
                When call setup::main::parse_args --domain 'app.localhost/api'
                The status should equal "${E_ARGS}"
                The stdout should be blank
                The stderr should include 'is not a valid hostname: use alphanumeric, hyphens, dots only'
            End

            It 'fails when option does not end with .localhost'
                When call setup::main::parse_args --domain 'app.com'
                The status should equal "${E_ARGS}"
                The stdout should be blank
                The stderr should include 'is not a valid hostname: must end with .localhost'
            End

        End

        It "doesn't allow extra options"
            When call setup::main::parse_args -a
            The status should equal "${E_ARGS}"
            The stdout should be blank
            The stderr should include "unknown option '-a'"
        End

    End

    # ==========================================================================
    # setup::main::cleanup
    # ==========================================================================
    Describe 'setup::main::cleanup'

        It 'does nothing when the script succeeds'
            When call setup::main::cleanup
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        It 'propagates error code'
            wrapper::setup::main::cleanup() {
                local -i exit_status

                return_code() {
                    return "$1"
                }

                return_code 1
                setup::main::cleanup
                exit_status=$?
                [[ "${exit_status}" -eq 1 ]] && printf 'success 1\n' || printf 'error 1\n'

                return_code 2
                setup::main::cleanup
                exit_status=$?
                [[ "${exit_status}" -eq 2 ]] && printf 'success 2\n' || printf 'error 2\n'
            }

            When call wrapper::setup::main::cleanup 1
            The status should be success
            The line 1 of stdout should equal 'success 1'
            The line 2 of stdout should equal 'success 2'
            The stderr should be blank
        End

        It 'leaves install-dir untouched on success'
            wrapper::setup::main::cleanup() {
                local -i exit_status
                local real_install_dir

                real_install_dir="${INSTALL_DIR:-}"
                INSTALL_DIR="$(mktemp -d -t shellcheck-setup.XXXXXXXXXX)"
                setup::main::cleanup
                exit_status=$?
                if [[ -d "${INSTALL_DIR}" ]]
                then
                    printf 'success\n'
                    rm -r "${INSTALL_DIR}"
                else
                    printf 'error\nDirectory should not have been deleted\n'
                fi
                INSTALL_DIR="${real_install_dir}"

                return "${exit_status}"
            }

            When call wrapper::setup::main::cleanup
            The status should be success
            The stdout should equal 'success'
            The stderr should be blank
        End

        It 'removes install-dir on error'
            wrapper::setup::main::cleanup() {
                local -i exit_status
                local real_install_dir

                f() { return 2; }

                real_install_dir="${INSTALL_DIR:-}"
                INSTALL_DIR="$(mktemp -d -t shellcheck-setup.XXXXXXXXXX)"
                f
                setup::main::cleanup
                exit_status=$?
                if [[ -d "${INSTALL_DIR}" ]]
                then
                    printf 'error\nDirectory should have been deleted'
                    rm -r "${INSTALL_DIR}"
                else
                    printf 'success\n'
                fi
                INSTALL_DIR="${real_install_dir}"

                return "${exit_status}"
            }

            When call wrapper::setup::main::cleanup
            The status should equal 2
            The line 1 of stdout should equal '  … cleaning up incomplete installation'
            The line 2 of stdout should equal 'success'
            The stderr should be blank
        End

        It 'runs make down before removing install-dir when a Makefile exists'
            wrapper::setup::main::cleanup() {
                local -i exit_status
                local make_call_file
                local real_install_dir

                f() { return 2; }

                make() {
                    if [[ "$*" == *-qp* ]]
                    then
                        printf 'down:\n'

                        return 0
                    fi
                    printf '%s\n' "$*" > "${make_call_file}"

                    return 0
                }

                real_install_dir="${INSTALL_DIR:-}"
                INSTALL_DIR="$(mktemp -d -t shellcheck-setup.XXXXXXXXXX)"
                make_call_file="$(mktemp -t shellcheck-setup-make.XXXXXXXXXX)"
                touch "${INSTALL_DIR}/Makefile"

                f
                setup::main::cleanup
                exit_status=$?

                if [[ -d "${INSTALL_DIR}" ]]
                then
                    printf 'error\nDirectory should have been deleted\n'
                    rm -r "${INSTALL_DIR}"
                else
                    printf 'success\n'
                fi

                cat "${make_call_file}"
                rm -f "${make_call_file}"
                INSTALL_DIR="${real_install_dir}"

                return "${exit_status}"
            }

            When call wrapper::setup::main::cleanup
            The status should equal 2
            The line 1 of stdout should equal '  … cleaning up incomplete installation'
            The line 2 of stdout should equal 'success'
            The line 3 of stdout should match pattern "-C * --no-print-directory down"
            The stderr should be blank
        End

    End

    # ==========================================================================
    # setup::main::interrupt
    # ==========================================================================
    Describe 'setup::main::interrupt'

        It 'runs cleanup with the provided status and exits with that status'
            wrapper::setup::main::interrupt() {
                local -i exit_status

                setup::main::cleanup() {
                    printf 'cleanup status: %s\n' "$1"

                    return "$1"
                }

                setup::main::interrupt 130
                exit_status=$?

                return ${exit_status}
            }

            When call wrapper::setup::main::interrupt
            The status should equal 130
            The stdout should equal 'cleanup status: 130'
            The stderr should be blank
        End

        It 'supports SIGTERM-style exit status'
            wrapper::setup::main::interrupt() {
                local -i exit_status

                setup::main::cleanup() {
                    printf 'cleanup status: %s\n' "$1"

                    return "$1"
                }

                setup::main::interrupt 143
                exit_status=$?

                return ${exit_status}
            }

            When call wrapper::setup::main::interrupt
            The status should equal 143
            The stdout should equal 'cleanup status: 143'
            The stderr should be blank
        End

        It 'does not run the EXIT trap again after cleanup'
            wrapper::setup::main::interrupt() {
                local -i exit_status

                trap 'printf "exit trap ran\n"' EXIT

                setup::main::cleanup() {
                    printf 'cleanup ran\n'

                    return "$1"
                }

                setup::main::interrupt 130
                exit_status=$?

                return ${exit_status}
            }

            When call wrapper::setup::main::interrupt
            The status should equal 130
            The stdout should equal 'cleanup ran'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # setup::main::project_install
    # ==========================================================================
    Describe 'setup::main::project_install'

        It 'invokes make install in the install directory with FIX_CODE=1'
            make() { printf 'FIX_CODE=%s args=%s\n' "${FIX_CODE:-unset}" "$*"; }

            INSTALL_DIR='/tmp/project-install-dir'
            When call setup::main::project_install
            The status should be success
            The stdout should include 'FIX_CODE=1'
            The stdout should include '-C /tmp/project-install-dir --no-print-directory install'
            The stderr should be blank
        End

        It 'propagates a non-zero exit status when make install fails'
            make() { return 42; }

            INSTALL_DIR='/tmp/project-install-dir'
            When call setup::main::project_install
            The status should equal 42
            The stdout should be blank
            The stderr should be blank
        End

    End

    # ==========================================================================
    # setup::main
    # ==========================================================================
    Describe 'setup::main'

        setup::main::parse_args() { DOMAIN='custom.localhost'; INSTALL_DIR='/tmp/not-used'; }
        requirements::main() { :; }
        project::init::main() { :; }
        symfony::bootstrap::main() { :; }
        reconcile::main() { :; }
        setup::main::project_install() { :; }
        setup::main::print_summary() { :; }

        It 'succeeds when all underlying functions succeed'
            When call setup::main
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        It 'propagates error when setup::main::parse_args fails'
            setup::main::parse_args() { return 99; }

            When call setup::main
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

        It 'returns 0 when setup::main::parse_args prints the help'
            setup::main::parse_args() { return "${E_HELP}"; }

            When call setup::main
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        It 'propagates error when requirements::main fails'
            requirements::main() { return 99; }

            When call setup::main
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

        It 'propagates error when project::init::main fails'
            project::init::main() { return 99; }

            When call setup::main
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

        It 'propagates error when symfony::bootstrap::main fails'
            symfony::bootstrap::main() { return 99; }

            When call setup::main
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

        It 'propagates error when reconcile::main fails'
            reconcile::main() { return 99; }

            When call setup::main
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

        It 'overrides error from setup::main::project_install when it fails'
            setup::main::project_install() { return 99; }

            When call setup::main
            The status should equal "${E_PROJECT_INSTALL}"
            The stdout should be blank
            The stderr should be blank
        End

    End

    # ==========================================================================
    # setup::main::print_summary
    # ==========================================================================
    Describe 'setup::main::print_summary'

        output::print_success() { :; }

        It 'includes the install directory in stdout'
            When call setup::main::print_summary '/srv/myapp' 'myapp.localhost'
            The status should be success
            The stdout should include '/srv/myapp'
            The stderr should be blank
        End

        It 'includes the app URL with https scheme in stdout'
            When call setup::main::print_summary '/srv/myapp' 'myapp.localhost'
            The status should be success
            The stdout should include 'https://myapp.localhost'
            The stderr should be blank
        End

        It 'includes the next steps doc path in stdout'
            When call setup::main::print_summary '/srv/myapp' 'myapp.localhost'
            The status should be success
            The stdout should include '/srv/myapp/docs/001-project-setup.md'
            The stderr should be blank
        End

    End

End
