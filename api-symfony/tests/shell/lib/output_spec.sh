Describe 'lib/output.sh'
    TEST_FLAG=true
    Include lib/output.sh

    # ==========================================================================
    # output::help
    # ==========================================================================
    Describe 'output::help'

        It 'outputs the usage line'
            When call output::help
            The status should be success
            The stdout should include 'Usage:'
            The stdout should include '<install-dir>'
            The stderr should be blank
        End

        It 'documents the --domain option'
            When call output::help
            The status should be success
            The stdout should include '--domain'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # output::print_error
    # ==========================================================================
    Describe 'output::print_error'

        It 'outputs the stage and hint'
            When call output::print_error 'Argument parsing' 'Use --help for usage'
            The status should be success
            The stdout should include 'Argument parsing'
            The stdout should include 'Use --help for usage'
            The stderr should be blank
        End

        It 'appends the optional command output below the hint'
            When call output::print_error 'Pulling images' 'unable to pull docker image' 'docker: command failed'
            The status should be success
            The stdout should include 'Pulling images'
            The stdout should include 'unable to pull docker image'
            The stdout should include 'docker: command failed'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # output::print_parse_error
    # ==========================================================================
    Describe 'output::print_parse_error'

        It 'outputs the message and a --help suggestion to stderr'
            When call output::print_parse_error '--domain requires a value'
            The status should be success
            The stdout should be blank
            The stderr should include 'error:'
            The stderr should include '--domain requires a value'
            The stderr should include '--help'
        End

    End

    # ==========================================================================
    # output::print_stage
    # ==========================================================================
    Describe 'output::print_stage'

        It 'outputs the icon and title'
            When call output::print_stage '🔍' 'Checking prerequisites'
            The status should be success
            The stdout should include '🔍'
            The stdout should include 'Checking prerequisites'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # output::print_success
    # ==========================================================================
    Describe 'output::print_success'

        It 'outputs the message with a checkmark'
            When call output::print_success 'Docker found'
            The status should be success
            The stdout should include 'Docker found'
            The stdout should include '✓'
            The stderr should be blank
        End

    End

End
