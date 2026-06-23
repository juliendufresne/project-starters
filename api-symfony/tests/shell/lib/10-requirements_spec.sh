Describe 'lib/10-requirements.sh'
    TEST_FLAG=true
    Include lib/10-requirements.sh

    # Isolate PATH so real system binaries are not found.
    # Shell functions (mocks) are still resolved by name, so Mock still works.
    empty_path() { PATH="/no-such-path-$$"; }

    # ==========================================================================
    # requirements::jq
    # ==========================================================================
    Describe 'requirements::jq'

        BeforeAll 'empty_path'

        It 'succeeds when jq is available'
            jq() { :; }

            When call requirements::jq
            The status should be success
            The stdout should include 'jq is installed and accessible'
            The stderr should be blank
        End

        It 'fails when jq is not in PATH'
            When call requirements::jq
            The status should equal 1
            The stdout should include 'jq is not installed or not accessible'
            The stdout should include 'install jq: https://jqlang.org/download/'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # requirements::mkcert
    # ==========================================================================
    Describe 'requirements::mkcert'

        BeforeAll 'empty_path'

        It 'succeeds when mkcert is available'
            mkcert() { :; }

            When call requirements::mkcert
            The status should be success
            The stdout should include 'mkcert is installed and accessible'
            The stderr should be blank
        End

        It 'succeeds and outputs nothing when mkcert is available and parameter is not 0'
            mkcert() { :; }

            When call requirements::mkcert 1
            The status should be success
            The stdout should not include 'mkcert is installed and accessible'
            The stderr should be blank
        End

        It 'fails when mkcert is not in PATH'
            When call requirements::mkcert
            The status should equal 1
            The stdout should include 'mkcert is not installed or not accessible'
            The stdout should include 'install mkcert: https://github.com/FiloSottile/mkcert#installation'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # requirements::docker_is_installed
    # ==========================================================================
    Describe 'requirements::docker_is_installed'

        BeforeAll 'empty_path'

        It 'succeeds when docker is available'
            docker() { :; }

            When call requirements::docker_is_installed
            The status should be success
            The stdout should include 'docker is installed and accessible'
            The stderr should be blank
        End

        It 'succeeds and outputs nothing when docker is available and parameter is set to 1'
            docker() { :; }

            When call requirements::docker_is_installed 1
            The status should be success
            The stdout should not include 'docker is installed and accessible'
            The stderr should be blank
        End

        It 'fails when docker is not installed'
            When call requirements::docker_is_installed
            The status should equal 1
            The stdout should include 'docker is not installed or not accessible'
            The stdout should include 'install Docker: https://docs.docker.com/get-docker'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # requirements::docker_is_running
    # ==========================================================================
    Describe 'requirements::docker_is_running'

        It 'succeeds when the docker daemon is running'
            docker() { :; }

            When call requirements::docker_is_running
            The status should be success
            The stdout should include 'docker daemon is running'
            The stderr should be blank
        End

        It 'fails when the docker daemon is not reachable'
            docker() { return 1; }

            When call requirements::docker_is_running
            The status should equal "${E_DOCKER_DOWN}"
            The stdout should include 'ensuring docker daemon is running'
            The stdout should include 'check daemon status and permissions: https://docs.docker.com/get-docker'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # requirements::domain_is_available
    # ==========================================================================
    Describe 'requirements::domain_is_available'

        It 'succeeds when the domain is free'
            docker() { :; }

            When call requirements::domain_is_available 'app.localhost'
            The status should be success
            The stdout should include "domain 'app.localhost' is available"
            The stderr should be blank
        End

        It 'fails when the domain is already in use'
            docker() { printf 'abc123\n'; }

            When call requirements::domain_is_available 'app.localhost'
            The status should equal "${E_DOMAIN_IN_USE}"
            The stdout should include "docker project 'app' is already running"
            The stdout should include "two projects named 'app' would build and run the same containers and images; stop it or use a different domain"
            The stderr should be blank
        End

    End

    # ==========================================================================
    # requirements::dev_tools
    # ==========================================================================
    Describe 'requirements::dev_tools'

        It 'succeeds when the dev-tools image already exists'
            docker() { :; }

            When call requirements::dev_tools
            The status should be success
            The stdout should include 'dev-tools image is ready'
            The stderr should be blank
        End

        It 'succeeds and builds the image when it does not exist'
            docker() {
                case "$*" in
                    'image inspect'*) return 1 ;;
                    *) : ;;
                esac
            }

            When call requirements::dev_tools
            The status should be success
            The stdout should include 'dev-tools image is ready'
            The stderr should be blank
        End

        It 'fails when the image does not exist and the build fails'
            docker() {
                case "$*" in
                    'image inspect'*) return 1 ;;
                    *) return 1 ;;
                esac
            }

            When call requirements::dev_tools
            The status should equal "${E_DEV_TOOLS}"
            The stdout should include 'failed to build dev-tools image'
            The stdout should include 'check docker is running and see output below'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # requirements::github_workflows
    # ==========================================================================
    Describe 'requirements::github_workflows'

        It 'succeeds when GitHub workflow files are valid'
            make() { :; }

            When call requirements::github_workflows
            The status should be success
            The stdout should include 'GitHub workflow files are valid'
            The stderr should be blank
        End

        It 'fails when GitHub workflow files contain issues'
            make() { return 1; }

            When call requirements::github_workflows
            The status should equal "${E_GITHUB_WORKFLOWS}"
            The stdout should include 'GitHub workflow files contain issues'
            The stdout should include 'run make github-actions-outdated for details'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # requirements::main
    # ==========================================================================
    Describe 'requirements::main'

        # stub this function so output can be blank and fail if something is output
        output::print_stage() { :; }
        requirements::jq() { :; }
        requirements::mkcert() { :; }
        requirements::docker_is_installed() { :; }
        requirements::docker_is_running() { :; }
        requirements::domain_is_available() { :; }
        requirements::dev_tools() { :; }
        requirements::github_workflows() { :; }

        It 'succeeds when all requirements are met'
            When call requirements::main 'app.localhost'
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when jq is not in PATH'
            requirements::jq() { return 2; }
            requirements::mkcert() { :; }
            requirements::docker_is_installed() { :; }

            When call requirements::main 'app.localhost'
            The status should equal "${E_SOFTWARE_REQUIREMENTS}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when mkcert is not in PATH'
            requirements::jq() { :; }
            requirements::mkcert() { return 2; }
            requirements::docker_is_installed() { :; }

            When call requirements::main 'app.localhost'
            The status should equal "${E_SOFTWARE_REQUIREMENTS}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when docker is not in PATH'
            requirements::jq() { :; }
            requirements::mkcert() { :; }
            requirements::docker_is_installed() { return 2; }

            When call requirements::main 'app.localhost'
            The status should equal "${E_SOFTWARE_REQUIREMENTS}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when jq and mkcert are not in PATH'
            requirements::jq() { return 2; }
            requirements::mkcert() { return 3; }
            requirements::docker_is_installed() { :; }

            When call requirements::main 'app.localhost'
            The status should equal "${E_SOFTWARE_REQUIREMENTS}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when jq and docker are not in PATH'
            requirements::jq() { return 2; }
            requirements::mkcert() { :; }
            requirements::docker_is_installed() { return 4; }

            When call requirements::main 'app.localhost'
            The status should equal "${E_SOFTWARE_REQUIREMENTS}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when mkcert and docker are not in PATH'
            requirements::jq() { :; }
            requirements::mkcert() { return 3; }
            requirements::docker_is_installed() { return 4; }

            When call requirements::main 'app.localhost'
            The status should equal "${E_SOFTWARE_REQUIREMENTS}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when jq, mkcert and docker are not in PATH'
            requirements::jq() { return 2; }
            requirements::mkcert() { return 3; }
            requirements::docker_is_installed() { return 4; }

            When call requirements::main 'app.localhost'
            The status should equal "${E_SOFTWARE_REQUIREMENTS}"
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when all software is installed but docker is not running'
            requirements::docker_is_running() { return 2; }

            When call requirements::main 'app.localhost'
            The status should equal 2
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when project is already running in docker'
            requirements::domain_is_available() { return 2; }

            When call requirements::main 'app.localhost'
            The status should equal 2
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when the dev-tools image cannot be built'
            requirements::dev_tools() { return 2; }

            When call requirements::main 'app.localhost'
            The status should equal 2
            The stdout should be blank
            The stderr should be blank
        End

        It 'fails when GitHub workflow files contain issues'
            requirements::github_workflows() { return 2; }

            When call requirements::main 'app.localhost'
            The status should equal 2
            The stdout should be blank
            The stderr should be blank
        End

    End

End
