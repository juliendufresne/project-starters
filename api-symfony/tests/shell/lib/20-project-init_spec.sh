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
    # project::init::import_templates
    # ==========================================================================
    Describe 'project::init::import_templates'

        It 'imports template files into the installation directory when templates are copied successfully'
            wrapper::project::init::import_templates() {
                local exit_status
                local fake_root
                local install_dir
                local original_project_root

                install_dir="$(mktemp -d -t shellspec-20-project-init-XXXXXXXXXX)"
                fake_root="$(mktemp -d -t shellspec-20-project-init-XXXXXXXXXX)"

                mkdir -p "${fake_root}/templates/nested"
                printf 'hello\n' > "${fake_root}/templates/file.txt"
                printf 'world\n' > "${fake_root}/templates/nested/file2.txt"

                original_project_root="${PROJECT_ROOT}"
                PROJECT_ROOT="${fake_root}"
                project::init::import_templates "${install_dir}"
                exit_status=$?
                PROJECT_ROOT="${original_project_root}"

                printf '%s\n' "$(cat "${install_dir}/file.txt" || true)"
                printf '%s\n' "$(cat "${install_dir}/nested/file2.txt" || true)"

                rm -rf "${install_dir}" "${fake_root}"

                return "${exit_status}"
            }

            When call wrapper::project::init::import_templates
            The status should be success
            The stdout should include 'template files imported'
            The stdout should include 'hello'
            The stdout should include 'world'
            The stderr should be blank
        End

        It 'does not import var folder if present in the template dir'
            wrapper::project::init::import_templates() {
                local exit_status
                local fake_root
                local install_dir
                local original_project_root

                install_dir="$(mktemp -d -t shellspec-20-project-init-XXXXXXXXXX)"
                fake_root="$(mktemp -d -t shellspec-20-project-init-XXXXXXXXXX)"

                mkdir -p "${fake_root}/templates/var"

                original_project_root="${PROJECT_ROOT}"
                PROJECT_ROOT="${fake_root}"
                project::init::import_templates "${install_dir}"
                exit_status=$?
                PROJECT_ROOT="${original_project_root}"

                if [[ -d "${install_dir}/var" ]]
                then
                    printf 'Error: var folder not removed\n'
                fi

                rm -rf "${install_dir}" "${fake_root}"

                return "${exit_status}"
            }

            When call wrapper::project::init::import_templates
            The status should be success
            The stdout should include 'template files imported'
            The stdout should not include 'var folder not removed'
            The stderr should be blank
        End

        It 'fails when template copying fails'
            wrapper::project::init::import_templates() {
                cp() {
                    printf '%s\n' 'mock cp failure'
                    return 1
                }

                project::init::import_templates /tmp/install-dir
                local exit_status=$?

                return "${exit_status}"
            }

            When call wrapper::project::init::import_templates
            The status should equal "${E_TEMPLATES_NOT_IMPORTED}"
            The stdout should include "cannot import templates to '/tmp/install-dir'"
            The stdout should include 'check permissions'
            The stdout should include 'mock cp failure'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # project::init::update_dot_env
    # ==========================================================================
    Describe 'project::init::update_dot_env'

        It 'replaces DOMAIN and PROJECT_NAME in .env'
            wrapper::project::init::update_dot_env() {
                local dir
                local exit_status

                dir="$(mktemp -d -t shellspec-20-project-init-XXXXXXXXXX)"
                mkdir -p "${dir}/ops/docker"
                printf 'DOMAIN=old.localhost\nPROJECT_NAME=old\n' > "${dir}/ops/docker/.env"
                project::init::update_dot_env "${dir}" 'myapp.localhost'
                exit_status=$?
                cat "${dir}/ops/docker/.env"
                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::project::init::update_dot_env
            The status should be success
            The stdout should include 'DOMAIN=myapp.localhost'
            The stdout should include 'PROJECT_NAME=myapp'
            The stdout should include 'ops/docker/.env file customized'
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
        project::init::import_templates() { :; }
        project::init::update_dot_env() { :; }

        It 'succeeds when all subfunctions succeed'
            When call project::init::main /tmp-not-used 'app.localhost'
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when it can not create directory'
            project::init::create_dir() { printf 'output\n'; printf 'error\n' >&2; return 99; }

            When call project::init::main /tmp-not-used 'app.localhost'
            The status should equal 99
            The stdout should equal 'output'
            The stderr should equal 'error'
        End

        It 'fails when templates import fails'
            project::init::import_templates() { printf 'output\n'; printf 'error\n' >&2; return 99; }

            When call project::init::main /tmp-not-used 'app.localhost'
            The status should equal 99
            The stdout should equal 'output'
            The stderr should equal 'error'
        End

        It 'fails when dot env update fails'
            project::init::update_dot_env() { printf 'output\n'; printf 'error\n' >&2; return 99; }

            When call project::init::main /tmp-not-used 'app.localhost'
            The status should equal 99
            The stdout should equal 'output'
            The stderr should equal 'error'
        End

    End

End
