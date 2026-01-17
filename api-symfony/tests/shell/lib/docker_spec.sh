Describe 'lib/docker.sh'
    TEST_FLAG=true
    Include lib/docker.sh

    # ==========================================================================
    # docker::dev_tools::image_name
    # ==========================================================================
    Describe 'docker::dev_tools::image_name'

        wrapper::docker::dev_tools::image_name() {
            local -i exit_status
            local real_dev_image
            local real_project_root
            local tmp_dir

            real_dev_image="${DEV_IMAGE:-}"
            real_project_root="${PROJECT_ROOT:-}"
            tmp_dir="$(mktemp -d -t shellcheck-docker.XXXXXXXXXX)"
            mkdir -p "${tmp_dir}/templates/ops/docker"
            PROJECT_ROOT="${tmp_dir}"
            unset DEV_IMAGE

            "$@"  # optional setup callback

            docker::dev_tools::image_name
            exit_status=$?

            PROJECT_ROOT="${real_project_root}"
            if [[ -n "${real_dev_image}" ]]
            then
                DEV_IMAGE="${real_dev_image}"
            else
                unset DEV_IMAGE
            fi
            rm -rf "${tmp_dir}"

            return "${exit_status}"
        }

        noop() { :; }

        write_env() {
            printf 'DEV_IMAGE=%s\n' "$1" > "${PROJECT_ROOT}/templates/ops/docker/.env"
        }

        write_env_local() {
            printf 'DEV_IMAGE=%s\n' "$1" > "${PROJECT_ROOT}/templates/ops/docker/.env.local"
        }

        write_env_without_dev_image() {
            printf 'OTHER_VAR=value\n' > "${PROJECT_ROOT}/templates/ops/docker/.env"
        }

        It 'falls back to dev-tools when neither .env nor .env.local exist'
            When call wrapper::docker::dev_tools::image_name noop
            The status should be success
            The stdout should equal 'dev-tools'
            The stderr should be blank
        End

        It 'reads DEV_IMAGE from templates/ops/docker/.env'
            setup() { write_env 'custom-image'; }

            When call wrapper::docker::dev_tools::image_name setup
            The status should be success
            The stdout should equal 'custom-image'
            The stderr should be blank
        End

        It 'reads DEV_IMAGE from templates/ops/docker/.env.local'
            setup() { write_env_local 'local-image'; }

            When call wrapper::docker::dev_tools::image_name setup
            The status should be success
            The stdout should equal 'local-image'
            The stderr should be blank
        End

        It 'templates/ops/docker/.env.local overrides templates/ops/docker/.env'
            setup() {
                write_env 'from-env'
                write_env_local 'from-local'
            }

            When call wrapper::docker::dev_tools::image_name setup
            The status should be success
            The stdout should equal 'from-local'
            The stderr should be blank
        End

        It 'falls back to dev-tools when .env exists but does not set DEV_IMAGE'
            When call wrapper::docker::dev_tools::image_name write_env_without_dev_image
            The status should be success
            The stdout should equal 'dev-tools'
            The stderr should be blank
        End

        It 'does not leak DEV_IMAGE from the subshell to the caller'
            wrapper::docker::dev_tools::image_name::isolation() {
                local -i exit_status
                local real_dev_image
                local real_project_root
                local tmp_dir

                real_dev_image="${DEV_IMAGE:-}"
                real_project_root="${PROJECT_ROOT:-}"
                tmp_dir="$(mktemp -d -t shellcheck-docker.XXXXXXXXXX)"
                mkdir -p "${tmp_dir}/templates/ops/docker"
                PROJECT_ROOT="${tmp_dir}"
                DEV_IMAGE='caller-image'

                docker::dev_tools::image_name
                exit_status=$?

                printf '\ncaller_dev_image=%s\n' "${DEV_IMAGE}"

                PROJECT_ROOT="${real_project_root}"
                if [[ -n "${real_dev_image}" ]]
                then
                    DEV_IMAGE="${real_dev_image}"
                else
                    unset DEV_IMAGE
                fi
                rm -rf "${tmp_dir}"

                return "${exit_status}"
            }

            When call wrapper::docker::dev_tools::image_name::isolation
            The status should be success
            The line 1 of stdout should equal 'caller-image'
            The line 2 of stdout should equal 'caller_dev_image=caller-image'
            The stderr should be blank
        End

    End

End
