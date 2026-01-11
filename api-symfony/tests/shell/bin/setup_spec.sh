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
    # setup::main
    # ==========================================================================
    Describe 'setup::main'

        setup::main::parse_args() { DOMAIN='custom.localhost'; INSTALL_DIR='/tmp/not-used'; }
        requirements::main() { :; }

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

    End

End
