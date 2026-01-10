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

End
