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

    # ==========================================================================
    # docker::app::build
    # ==========================================================================
    Describe 'docker::app::build'

        It 'calls docker compose build'
            docker() { printf '%s\n' "$*"; }

            When call docker::app::build
            The status should be success
            The stdout should include 'compose'
            The stdout should include 'build'
            The stderr should be blank
        End

        It 'includes the compose file path'
            docker() { printf '%s\n' "$*"; }

            When call docker::app::build
            The status should be success
            The stdout should include 'ops/docker/compose.yaml'
            The stderr should be blank
        End

        It 'propagates docker compose failure'
            docker() { return 99; }

            When call docker::app::build
            The status should equal 99
            The stdout should be blank
            The stderr should be blank
        End

    End

    # ==========================================================================
    # docker::dev_tools::image_name
    # ==========================================================================
    Describe 'docker::dev_tools::image_name'

        wrapper::docker::dev_tools::image_name() {
            local real_dev_image
            local real_project_root
            local tmp_dir

            real_dev_image="${DEV_IMAGE:-}"
            real_project_root="${PROJECT_ROOT:-}"
            tmp_dir="$(mktemp -d -t shellcheck-docker.XXXXXXXXXX)"
            PROJECT_ROOT="${tmp_dir}"
            unset DEV_IMAGE

            "$@"  # optional setup callback

            local -i exit_status
            docker::dev_tools::image_name
            exit_status=$?

            PROJECT_ROOT="${real_project_root}"
            [[ -n "${real_dev_image}" ]] && DEV_IMAGE="${real_dev_image}" || unset DEV_IMAGE
            rm -r "${tmp_dir}"

            return "${exit_status}"
        }

        noop() { :; }

        write_env() {
            mkdir -p "${PROJECT_ROOT}/ops/docker"
            printf 'DEV_IMAGE=%s\n' "$1" > "${PROJECT_ROOT}/ops/docker/.env"
        }

        write_env_local() {
            mkdir -p "${PROJECT_ROOT}/ops/docker"
            printf 'DEV_IMAGE=%s\n' "$1" > "${PROJECT_ROOT}/ops/docker/.env.local"
        }

        It 'returns DEV_IMAGE from environment when set'
            DEV_IMAGE=env-image
            When call docker::dev_tools::image_name
            The status should be success
            The stdout should equal 'env-image'
            The stderr should be blank
        End

        It 'falls back to dev-tools when no env var and no ops/docker/.env files'
            When call wrapper::docker::dev_tools::image_name noop
            The status should be success
            The stdout should equal 'dev-tools'
            The stderr should be blank
        End

        It 'reads from ops/docker/.env when DEV_IMAGE is not in environment'
            When call wrapper::docker::dev_tools::image_name write_env dot-env-image
            The status should be success
            The stdout should equal 'dot-env-image'
            The stderr should be blank
        End

        It 'ops/docker/.env.local overrides ops/docker/.env'
            setup() {
                write_env dot-env-image
                write_env_local dot-env-local-image
            }

            When call wrapper::docker::dev_tools::image_name setup
            The status should be success
            The stdout should equal 'dot-env-local-image'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # docker::dev_tools::build
    # ==========================================================================
    Describe 'docker::dev_tools::build'

        docker::dev_tools::image_name() { printf 'test-dev-tools'; }

        It 'calls docker build with the dev-tools image name and Dockerfile'
            docker() { printf '%s\n' "$*"; }

            When call docker::dev_tools::build
            The status should be success
            The stdout should include 'build'
            The stdout should include '-t'
            The stdout should include 'test-dev-tools'
            The stdout should include 'ops/docker/dev-tools/Dockerfile'
            The stderr should be blank
        End

        It 'propagates docker build failure'
            docker() { return 2; }

            When call docker::dev_tools::build
            The status should equal 2
            The stdout should be blank
            The stderr should be blank
        End

    End

    # ==========================================================================
    # docker::traefik::running_id
    # ==========================================================================
    Describe 'docker::traefik::running_id'

        It 'returns the container ID when traefik is running'
            docker() { printf 'abc123\n'; }

            When call docker::traefik::running_id
            The status should be success
            The stdout should equal 'abc123'
            The stderr should be blank
        End

        It 'returns empty output when traefik is not running'
            docker() { :; }

            When call docker::traefik::running_id
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        It 'propagates docker failure'
            docker() { return 1; }

            When call docker::traefik::running_id
            The status should equal 1
            The stdout should be blank
            The stderr should be blank
        End

    End

    # ==========================================================================
    # docker::traefik::start
    # ==========================================================================
    Describe 'docker::traefik::start'

        It 'calls docker compose up -d for the traefik compose file'
            docker() { printf '%s\n' "$*"; }

            When call docker::traefik::start
            The status should be success
            The stdout should include 'compose'
            The stdout should include 'ops/docker/traefik/compose.yaml'
            The stdout should include 'up'
            The stdout should include '-d'
            The stderr should be blank
        End

        It 'propagates docker compose failure'
            docker() { return 2; }

            When call docker::traefik::start
            The status should equal 2
            The stdout should be blank
            The stderr should be blank
        End

    End

End
