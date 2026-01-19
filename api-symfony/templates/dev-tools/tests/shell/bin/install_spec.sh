Describe 'dev-tools/bin/install'
    TEST_FLAG=true
    Include bin/install

    # ==========================================================================
    # install::interrupt
    # ==========================================================================
    Describe 'install::interrupt'

        It 'runs output cleanup with the provided exit status'
            output::cleanup() {
                printf 'output::cleanup %s called\n' "$1"
            }

            When call install::interrupt 130
            The status should equal 130
            The stdout should include 'output::cleanup 130 called'
            The stderr should be blank
        End

        It 'returns the provided SIGTERM exit status'
            output::cleanup() {
                printf 'output::cleanup %s called\n' "$1"
            }

            When call install::interrupt 143
            The status should equal 143
            The stdout should include 'output::cleanup 143 called'
            The stderr should be blank
        End

        It 'clears EXIT, SIGINT and SIGTERM traps before cleanup'
            output::cleanup() {
                printf 'output::cleanup %s called\n' "$1"
                trap -p EXIT
                trap -p SIGINT
                trap -p SIGTERM
            }

            trap 'printf "exit trap still active\n"' EXIT
            trap 'printf "sigint trap still active\n"' SIGINT
            trap 'printf "sigterm trap still active\n"' SIGTERM

            When call install::interrupt 130
            The status should equal 130
            The stdout should include 'output::cleanup 130 called'
            The stdout should not include 'exit trap still active'
            The stdout should not include 'sigint trap still active'
            The stdout should not include 'sigterm trap still active'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # install::configure::stop_app
    # ==========================================================================
    Describe 'install::configure::stop_app'

        It 'fails when make down fails'
            make() { printf 'down output\n'; printf 'down stderr\n' >&2; return 2; }

            When call install::configure::stop_app
            The status should equal ${E_INSTALL_DOCKER_DOWN}
            The stdout should include 'stopping docker app'
            The stdout should include 'failed to stop docker app'
            The stdout should include 'down output'
            The stdout should include 'down stderr'
            The stderr should be blank
        End

        It 'succeeds when make down succeeds'
            make() { printf 'down output\n'; printf 'down stderr\n' >&2; }

            When call install::configure::stop_app
            The status should be success
            The stdout should include 'stopping docker app'
            The stdout should include 'docker app stopped'
            The stdout should not include 'down output'
            The stdout should not include 'down stderr'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # install::main
    # ==========================================================================
    Describe 'install::main'

        install::configure::stop_app() { printf 'install::configure::stop_app called\n'; }

        It 'fails when it could not stop app'
            install::configure::stop_app() { printf 'install::configure::stop_app called\n'; return ${E_INSTALL_DOCKER_DOWN}; }

            When call install::main
            The status should equal ${E_INSTALL_DOCKER_DOWN}
            The stdout should include 'Configuring project'
            The stdout should include 'install::configure::stop_app called'
            The stderr should be blank
        End

        It 'succeeds when it can stop app'
            When call install::main
            The status should be success
            The stdout should include 'Configuring project'
            The stdout should include 'install::configure::stop_app called'
            The stderr should be blank
        End

    End

End
