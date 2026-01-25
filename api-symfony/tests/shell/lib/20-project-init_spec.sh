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
    # project::init::update_dockerfile
    # ==========================================================================
    Describe 'project::init::update_dockerfile'

        It 'succeeds and edits Dockerfile'
            docker::tag::finder::main() { printf '1.1.1-php2.2.2-alpine'; }
            docker() { [[ "$*" != *inspect* ]] || printf 'dunglas/frankenphp@sha256:160923ef4c4c020e65b7431a14e4e2874825c106fab6630d0332d2ab475907dd'; }

            wrapper::project::init::update_dockerfile() {
                local dir
                local exit_status

                dir="$(mktemp -d -t shellspec-20-project-init-XXXXXXXXXX)"
                mkdir -p "${dir}/ops/docker/app"
                cat > "${dir}/ops/docker/app/Dockerfile" <<- DOCKERFILE_EOF
					{PHP version}
					{FrankenPHP version}
					FROM replace_me_with_digest
				DOCKERFILE_EOF
                project::init::update_dockerfile "${dir}" /tmp/not-used
                exit_status=$?
                cat "${dir}/ops/docker/app/Dockerfile"
                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::project::init::update_dockerfile
            The status should be success
            The line 1 of stdout should include 'finding latest FrankenPHP docker image'
            The line 2 of stdout should include 'latest FrankenPHP docker image: dunglas/frankenphp:1.1.1-php2.2.2-alpine'
            The stdout should include 'FROM dunglas/frankenphp@sha256:160923ef4c4c020e65b7431a14e4e2874825c106fab6630d0332d2ab475907dd'
            The stdout should include '1.1.1'
            The stdout should include '2.2.2'
            The stderr should be blank
        End

        It 'fails when docker::tag::finder::main fails'
            docker::tag::finder::main() { printf 'output is displayed'; return 2; }

            When call project::init::update_dockerfile /tmp/not-used /tmp/not-used
            The status should equal "${E_DOCKERFILE}"
            The stdout should include 'unable to find latest docker tags'
            The stdout should include 'output is displayed'
            The stderr should be blank
        End

        It 'fails when no tags are found'
            docker::tag::finder::main() { printf 'not a valid tag'; }

            When call project::init::update_dockerfile /tmp/not-used /tmp/not-used
            The status should equal "${E_DOCKERFILE}"
            The stdout should include 'image dunglas/frankenphp has no tags corresponding to the pattern'
            The stdout should not include 'not a valid tag'
            The stderr should be blank
        End

        It 'fails when docker is not able to pull image'
            docker::tag::finder::main() { printf '1.1.1-php2.2.2-alpine'; }
            docker() { printf 'output is displayed'; return 99; }

            When call project::init::update_dockerfile /tmp/not-used /tmp/not-used
            The status should equal "${E_DOCKERFILE}"
            The stdout should include 'latest FrankenPHP docker image: dunglas/frankenphp:1.1.1-php2.2.2-alpine'
            The stdout should include 'unable to pull docker image'
            The stdout should include 'output is displayed'
            The stderr should be blank
        End

        It 'fails when docker is not able to inspect image'
            docker::tag::finder::main() { printf '1.1.1-php2.2.2-alpine'; }
            docker() { [[ "$*" != *inspect* ]] || { printf 'output is displayed\n'; return 99; } }

            When call project::init::update_dockerfile /tmp/not-used /tmp/not-used
            The status should equal "${E_DOCKERFILE}"
            The stdout should include 'latest FrankenPHP docker image: dunglas/frankenphp:1.1.1-php2.2.2-alpine'
            The stdout should include 'docker inspect'
            The stdout should include '# fails'
            The stdout should include 'output is displayed'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # project::init::create_composer_files
    # ==========================================================================
    Describe 'project::init::create_composer_files'

        It 'creates composer.json and composer.lock'
            wrapper::project::init::create_composer_files() {
                local dir
                local exit_status

                dir="$(mktemp -d -t shellspec-20-project-init-XXXXXXXXXX)"
                project::init::create_composer_files "${dir}"
                exit_status=$?
                cat "${dir}/composer.json"
                cat "${dir}/composer.lock"
                rm -rf "${dir}"

                return "${exit_status}"
            }

            When call wrapper::project::init::create_composer_files
            The status should be success
            The stdout should include '{}'
            The stdout should include 'dumb composer.(json|lock) created'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # project::init::init_git
    # ==========================================================================
    Describe 'project::init::init_git'

        It 'succeeds when git init succeeds'
            git() { :; }

            When call project::init::init_git /tmp/not-used
            The status should be success
            The stdout should include 'git repository initialized'
            The stderr should be blank
        End

        It 'fails when git init fails'
            git() { printf 'error'; return 2; }

            When call project::init::init_git /tmp/not-used
            The status should equal "${E_GIT_INIT}"
            The stdout should include 'unable to initialize git repository'
            The stdout should include 'git init failed'
            The stdout should include 'error'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # project::init::ensure_traefik_up
    # ==========================================================================
    Describe 'project::init::ensure_traefik_up'

        It 'succeeds without starting a new container when Traefik is already running'
            docker() { [[ "$1" != 'ps' ]] || printf 'abc123\n'; }

            When call project::init::ensure_traefik_up /tmp/not-used
            The status should be success
            The stdout should include 'traefik container is running'
            The stderr should be blank
        End

        It 'succeeds when Traefik is not running and compose starts it successfully'
            docker() { :; }

            When call project::init::ensure_traefik_up /tmp/not-used
            The status should be success
            The stdout should include 'traefik container is running'
            The stderr should be blank
        End

        It 'returns E_TRAEFIK when checking traefik container fails'
            docker() { printf 'extra output shown\n'; return 1; }

            When call project::init::ensure_traefik_up /tmp/not-used
            The status should equal "${E_TRAEFIK}"
            The stdout should include 'fail to start traefik container'
            The stdout should include 'check docker is running'
            The stdout should include 'extra output shown'
            The stderr should be blank
        End

        It 'returns E_TRAEFIK when traefik fails to start'
            docker() {
                if [[ "$1" == 'ps' ]]
                then
                    return 0
                fi
                printf 'extra output shown\n'
                return 1
            }

            When call project::init::ensure_traefik_up /tmp/not-used
            The status should equal "${E_TRAEFIK}"
            The stdout should include 'fail to start traefik container'
            The stdout should include 'check error output for more details'
            The stdout should include 'extra output shown'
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
        project::init::update_dockerfile() { :; }
        project::init::create_composer_files() { :; }
        project::init::init_git() { :; }
        project::init::ensure_traefik_up() { :; }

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

        It 'fails when it cannot update .env file'
            project::init::update_dot_env() { printf 'output\n'; printf 'error\n' >&2; return 99; }

            When call project::init::main /tmp-not-used 'app.localhost'
            The status should equal 99
            The stdout should equal 'output'
            The stderr should equal 'error'
        End

        It 'fails when it cannot update Dockerfile'
            project::init::update_dockerfile() { printf 'output\n'; printf 'error\n' >&2; return 99; }

            When call project::init::main /tmp-not-used 'app.localhost'
            The status should equal 99
            The stdout should equal 'output'
            The stderr should equal 'error'
        End

        It 'fails when it cannot create composer.json|.lock files'
            project::init::create_composer_files() { printf 'output\n'; printf 'error\n' >&2; return 99; }

            When call project::init::main /tmp-not-used 'app.localhost'
            The status should equal 99
            The stdout should equal 'output'
            The stderr should equal 'error'
        End

        It 'fails when it cannot initialize git repository'
            project::init::init_git() { printf 'output\n'; printf 'error\n' >&2; return 99; }

            When call project::init::main /tmp-not-used 'app.localhost'
            The status should equal 99
            The stdout should equal 'output'
            The stderr should equal 'error'
        End

        It 'fails when it cannot start traefik'
            project::init::ensure_traefik_up() { printf 'output\n'; printf 'error\n' >&2; return 99; }

            When call project::init::main /tmp-not-used 'app.localhost'
            The status should equal 99
            The stdout should equal 'output'
            The stderr should equal 'error'
        End

    End

End
