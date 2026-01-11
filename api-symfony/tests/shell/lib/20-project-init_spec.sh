Describe 'lib/20-project-init.sh'
    TEST_FLAG=true
    Include lib/20-project-init.sh

    # ==========================================================================
    # project::init::create_dir
    # ==========================================================================
    Describe 'project::init::create_dir'

        It 'creates the directory when it does not exist'
            wrapper::project::init::create_dir() {
                local dir
                local exit_status

                dir="$(mktemp -d -t shellspec-20-project-init-XXXXXXXXXX)"
                rmdir "${dir}"
                project::init::create_dir "${dir}"
                exit_status=$?
                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::project::init::create_dir
            The status should be success
            The stdout should include 'directory created'
            The stderr should be blank
        End

        It 'does nothing when the directory already exists'
            wrapper::project::init::create_dir() {
                local dir
                local exit_status

                dir="$(mktemp -d -t shellspec-20-project-init-XXXXXXXXXX)"
                project::init::create_dir "${dir}"
                exit_status=$?
                rmdir "${dir}"

                return "${exit_status}"
            }

            When call wrapper::project::init::create_dir
            The status should be success
            The stdout should include 'directory present'
            The stderr should be blank
        End

        It 'fails when the directory cannot be created'
            When call project::init::create_dir "/proc/invalid/no-permission/$$"
            The status should equal "${E_DIR_NOT_CREATED}"
            The stdout should include 'cannot create directory '
            The stdout should include 'check permissions or try a different location'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # project::init::main
    # ==========================================================================
    Describe 'project::init::main'

        # stub this function so output can be blank and fail if something is output
        output::print_stage() { :; }
        project::init::create_dir() { :; }

        It 'succeeds when all subfunctions succeed'
            When call project::init::main /tmp-not-used
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when it can not create directory'
            project::init::create_dir() { printf 'output\n'; printf 'error\n' >&2; return 99; }

            When call project::init::main /tmp-not-used
            The status should equal 99
            The stdout should equal 'output'
            The stderr should equal 'error'
        End

    End

End
