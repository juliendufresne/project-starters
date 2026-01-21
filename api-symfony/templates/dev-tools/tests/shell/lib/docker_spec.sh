Describe 'dev-tools/lib/docker.sh'
    TEST_FLAG=true
    Include lib/docker.sh

    # Isolate PATH so real system binaries are not found.
    # Shell functions (mocks) are still resolved by name, so Mock still works.
    empty_path() { PATH="/no-such-path-$$"; }

    # ==========================================================================
    # docker::is_installed
    # ==========================================================================
    Describe 'docker::is_installed'

        BeforeAll 'empty_path'

        It 'returns 1 when docker binary is not in PATH'
            When call docker::is_installed
            The status should equal 1
            The stdout should be blank
            The stderr should be blank
        End

        It 'returns 0 when docker binary is found'
            docker() { :; }

            When call docker::is_installed
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

    End

    # ==========================================================================
    # docker::is_running
    # ==========================================================================
    Describe 'docker::is_running'

        It 'returns 1 when docker info fails'
            docker() { return 1; }

            When call docker::is_running
            The status should equal 1
            The stdout should be blank
            The stderr should be blank
        End

        It 'returns 0 when docker info succeeds'
            docker() { :; }

            When call docker::is_running
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

    End

End
