Describe 'lib/output.sh'
    TEST_FLAG=true
    Include lib/output.sh

    # ==========================================================================
    # output::clear_pending::tty
    # ==========================================================================
    Describe 'output::clear_pending::tty'

        It 'outputs spaces to erase the pending line'
            When call output::clear_pending::tty 'Pulling Docker images'
            The status should be success
            The stdout should not be blank
            The stderr should be blank
        End

        It 'kills the spinner and resets the PID when one is active'
            wrapper::output::clear_pending::tty() {
                local -i exit_status

                sleep 100 &
                _OUTPUT_SPINNER_PID=$!

                output::clear_pending::tty 'Pulling Docker images'
                exit_status=$?

                printf 'spinner_pid=%d\n' "${_OUTPUT_SPINNER_PID}"

                return "${exit_status}"
            }

            When call wrapper::output::clear_pending::tty
            The status should be success
            The stdout should include 'spinner_pid=0'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # output::clear_pending
    # ==========================================================================
    Describe 'output::clear_pending'

        It 'is a no-op when no pending message is set'
            When call output::clear_pending
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        It 'produces no output on non-TTY when a pending message is set'
            _OUTPUT_PENDING_MESSAGE='Pulling images'
            When call output::clear_pending
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        Describe 'followed by print_success'

            pending_then_success() {
                output::print_pending 'Pulling images'
                output::print_success 'Images ready'
            }

            It 'shows the pending indicator then the success message'
                When call pending_then_success
                The status should be success
                The stdout should include '…'
                The stdout should include 'Pulling images'
                The stdout should include '✓'
                The stdout should include 'Images ready'
                The stderr should be blank
            End
        End

        Describe 'followed by print_error'

            pending_then_error() {
                output::print_pending 'Starting containers'
                output::print_error 'Starting containers' 'check docker is running'
            }

            It 'shows the pending indicator then the error message'
                When call pending_then_error
                The status should be success
                The stdout should include '…'
                The stdout should include 'Starting containers'
                The stdout should include '✗'
                The stdout should include 'check docker is running'
                The stderr should be blank
            End
        End

    End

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
    # output::print_pending::tty::loop
    # ==========================================================================
    Describe 'output::print_pending::tty::loop'

        wrapper::output::print_pending::tty::loop() {
            local -i exit_status
            local -i pid

            output::print_pending::tty::loop "$1" &
            pid=$!
            sleep 0.1
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null || true
            exit_status=$?

            printf 'loop started\n'

            return "${exit_status}"
        }

        It 'runs successfully as a background process'
            When call wrapper::output::print_pending::tty::loop 'Building Docker image'
            The status should be success
            The stdout should equal 'loop started'
            The stderr should be blank
        End

        It 'produces no output on non-TTY'
            wrapper::output::print_pending::tty::loop() {
                local -i exit_status
                local -i pid

                output::print_pending::tty::loop "$1" &
                pid=$!
                sleep 0.1
                kill "${pid}" 2>/dev/null
                wait "${pid}" 2>/dev/null || true
                exit_status=$?

                return "${exit_status}"
            }

            When call wrapper::output::print_pending::tty::loop 'Building Docker image'
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

    End

    # ==========================================================================
    # output::print_pending::tty
    # ==========================================================================
    Describe 'output::print_pending::tty'

        wrapper::output::print_pending::tty() {
            local -i exit_status
            local message

            message="$1"

            output::print_pending::tty "${message}"
            exit_status=$?

            if [[ "${_OUTPUT_SPINNER_PID}" -gt 0 ]]
            then
                kill "${_OUTPUT_SPINNER_PID}" 2>/dev/null
                wait "${_OUTPUT_SPINNER_PID}" 2>/dev/null || true
                printf 'spinner started\n'
            fi

            return "${exit_status}"
        }

        It 'prints the first spinner frame and message'
            When call wrapper::output::print_pending::tty 'Pulling images'
            The status should be success
            The stdout should include '⠋'
            The stdout should include 'Pulling images'
            The stderr should be blank
        End

        It 'starts a spinner background process'
            When call wrapper::output::print_pending::tty 'Pulling images'
            The status should be success
            The stdout should include 'spinner started'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # output::print_pending
    # ==========================================================================
    Describe 'output::print_pending'

        It 'prints an ellipsis and the message to stdout on non-TTY'
            When call output::print_pending 'Pulling images'
            The status should be success
            The stdout should include '…'
            The stdout should include 'Pulling images'
            The stderr should be blank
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
