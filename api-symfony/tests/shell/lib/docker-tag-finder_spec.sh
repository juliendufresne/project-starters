Describe 'lib/docker-tag-finder.sh'
    TEST_FLAG=true
    Include lib/docker-tag-finder.sh

    # ==========================================================================
    # docker::tag::finder::help
    # ==========================================================================
    Describe 'docker::tag::finder::help'

        It 'shows the help message'
            When call docker::tag::finder::help 15 20
            The status should be success
            The stdout should include 'Fetch and print all tag names for a Docker Hub repository.'
            The stdout should include 'Default: 15'
            The stdout should include 'Default: 20'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # docker::tag::finder::cache_folder
    # ==========================================================================
    Describe 'docker::tag::finder::cache_folder'

        It 'returns a path that contains the repository name'
            # prevent creating the folder
            mkdir() { :; }

            When call docker::tag::finder::cache_folder 'library/unknown' 100
            The status should be success
            The stdout should include 'library--unknown'
            The stderr should be blank
        End

        It "returns a path that contains today's date"
            # prevent creating the folder
            mkdir() { :; }

            When call docker::tag::finder::cache_folder 'alpine' 50
            The status should be success
            The stdout should include "$(date +%Y-%m-%d || true)"
            The stderr should be blank
        End

        It 'creates the cache directory on first call'
            wrapper::docker::tag::finder::cache_folder() {
                local dir

                dir="$(docker::tag::finder::cache_folder 'test/repo' 10)"
                if [[ -d "${dir}" ]]
                then
                    printf 'exists\n'
                    rm -r "${dir}"
                else
                    printf 'missing\n'
                fi
            }

            When call wrapper::docker::tag::finder::cache_folder
            The status should be success
            The stdout should equal 'exists'
            The stderr should be blank
        End

        It 'fails when we cannot create folder'
            mkdir() { printf 'shows\n'; return 1; }

            When call docker::tag::finder::cache_folder test/repo 10
            The status should equal "${E_DOCKER_TAG_CACHE_FOLDER}"
            The stdout should be blank
            The stderr should include 'could not create cache folder'
            The stderr should include 'shows'
        End

    End

    # ==========================================================================
    # docker::tag::finder::get_api_file
    # ==========================================================================
    Describe 'docker::tag::finder::get_api_file'

        It 'returns the path for page 1'
            When call docker::tag::finder::get_api_file /tmp/cache 1
            The status should be success
            The stdout should equal '/tmp/cache/page-1.json'
            The stderr should be blank
        End

        It 'returns the path for page 5'
            When call docker::tag::finder::get_api_file /tmp/cache 5
            The status should be success
            The stdout should equal '/tmp/cache/page-5.json'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # docker::tag::finder::retrieve_pages
    # ==========================================================================
    Describe 'docker::tag::finder::retrieve_pages'

        docker::tag::finder::get_api_file() { printf '%s/%s\n' "$1" "$2"; }

        curl_create_file() {
            local page="$1"
            local output_file="$2"

            printf '{"results":[{"name":"tag-%s"}]}\n' "${page}" > "${output_file}"
            printf '200'
        }

        test_files_exists() {
            local cache_folder
            local pages
            local page

            cache_folder="$1"
            pages="$2"
            for ((page=1;page<=pages;page++))
            do
                if [[ -f "${cache_folder}/${page}" ]]
                then
                    printf 'file %s exists\n' "${page}"
                else
                    printf 'file %d does not exist\n' "${page}"
                fi
            done
        }

        curl() {
            local url=''
            local output_file=''
            local page=''

            while [[ $# -gt 0 ]]
            do
                if [[ -z "${output_file}" && "$1" == '-o' && "$#" -gt 1 ]]
                then
                    output_file="$2"
                    continue
                fi
                # take last
                url="$1"
                shift
            done
            page="${url##*page=}"
            curl_create_file "${page}" "${output_file}"
        }

        It 'downloads all requested pages when every request succeeds'
            wrapper::docker::tag::finder::retrieve_pages() {
                local cache_folder
                local exit_status

                cache_folder="$(mktemp -d -t shellcheck-docker-tag-finder.XXXXXXXXXX)"

                docker::tag::finder::retrieve_pages 'library/busybox' 2 10 "${cache_folder}"
                exit_status=$?

                test_files_exists "${cache_folder}" 3

                rm -r "${cache_folder}"

                return "${exit_status}"
            }

            When call wrapper::docker::tag::finder::retrieve_pages
            The status should be success
            The stdout should include 'file 1 exists'
            The stdout should include 'file 2 exists'
            The stdout should include 'file 3 does not exist'
            The stderr should be blank
        End

        It 'skips curl when a page file already exists'
            wrapper::docker::tag::finder::retrieve_pages() {
                local cache_folder
                local exit_status

                cache_folder="$(mktemp -d -t shellcheck-docker-tag-finder.XXXXXXXXXX)"

                printf '%s\n' '{"results":[{"name":"cached"}]}' > "${cache_folder}/1"

                curl() {
                    printf 'curl should not be called\n' >&2
                    return 1
                }

                docker::tag::finder::retrieve_pages 'library/busybox' 1 10 "${cache_folder}"
                exit_status=$?
                rm -r "${cache_folder}"

                return "${exit_status}"
            }

            When call wrapper::docker::tag::finder::retrieve_pages
            The status should be success
            The stdout should be blank
            The stderr should not include 'curl should not be called'
        End

        It 'stops after a later page fails and removes the failed page file'
            curl_create_file() {
                local page="$1"
                local output_file="$2"

                if [[ "${page}" -eq 1 ]]
                then
                    printf '{"results":[{"name":"tag-%s"}]}\n' "${page}" > "${output_file}"
                    printf '200'

                    return 0
                fi

                printf '{"results":[{"name":"tag-%s"}]}\n' "${page}" > "${output_file}"
                printf '500'
            }

            wrapper::docker::tag::finder::retrieve_pages() {
                local cache_folder
                local exit_status

                cache_folder="$(mktemp -d)"

                # create a cache file after the fail
                touch "${cache_folder}/3"

                docker::tag::finder::retrieve_pages 'library/busybox' 3 10 "${cache_folder}"
                exit_status=$?
                test_files_exists "${cache_folder}" 3

                rm -r "${cache_folder}"

                return "${exit_status}"
            }

            When call wrapper::docker::tag::finder::retrieve_pages
            The status should be success
            The stdout should include 'file 1 exists'
            The stdout should include 'file 2 does not exist'
            The stdout should include 'file 3 does not exist'
            The stderr should be blank
        End

        It 'fails on page 1 and prints the repository-not-found message'
            wrapper::docker::tag::finder::retrieve_pages() {
                local cache_folder
                local exit_status

                cache_folder="$(mktemp -d)"

                touch "${cache_folder}/2"
                touch "${cache_folder}/3"
                curl() {
                    touch "${cache_folder}/1"
                    printf '404'
                }

                docker::tag::finder::retrieve_pages 'library/does-not-exist' 3 10 "${cache_folder}"
                exit_status="$?"
                test_files_exists "${cache_folder}" 3

                rm -r "${cache_folder}"

                return "${exit_status}"
            }

            When call wrapper::docker::tag::finder::retrieve_pages
            The status should be failure
            The stdout should include 'file 1 does not exist'
            The stdout should include 'file 2 does not exist'
            The stdout should include 'file 3 does not exist'
            The stderr should include 'Unable to find the repository in the docker hub'
        End

    End

    # ==========================================================================
    # docker::tag::finder::get_tag_file
    # ==========================================================================
    Describe 'docker::tag::finder::get_tag_file'

        It 'converts the slash in the repo name to double-dash'
            When call docker::tag::finder::get_tag_file '/tmp/cache' 'dunglas/frankenphp'
            The status should be success
            The stdout should equal '/tmp/cache/dunglas--frankenphp.json'
            The stderr should be blank
        End

        It 'returns the path for a library image'
            When call docker::tag::finder::get_tag_file '/tmp/cache' 'library/alpine'
            The status should be success
            The stdout should equal '/tmp/cache/library--alpine.json'
            The stderr should be blank
        End

    End

    # ==========================================================================
    # docker::tag::finder::extract_all_tags
    # ==========================================================================
    Describe 'docker::tag::finder::extract_all_tags'

        It 'removes an existing tag file before recreating it'
            wrapper::docker::tag::finder::extract_all_tags() {
                local cache_folder
                local exit_status

                cache_folder="$(mktemp -d -t shellcheck-docker-tag-finder.XXXXXXXXXX)"
                printf 'stale-content\n' > "${cache_folder}/aaa.json"

                docker::tag::finder::get_tag_file() { printf '%s/%s.json\n' "$1" 'aaa'; }

                docker::tag::finder::get_api_file() { :; }

                jq() { :; }

                docker::tag::finder::extract_all_tags 'library/alpine' 1 100 "${cache_folder}"
                exit_status=$?
                cat "${cache_folder}/aaa.json"

                rm -r "${cache_folder}"

                return "${exit_status}"
            }

            When call wrapper::docker::tag::finder::extract_all_tags
            The status should be success
            The stdout should not include 'stale-content'
            The stderr should be blank
        End

        It 'extracts tags from all existing pages and stops at the first missing api file'
            wrapper::docker::tag::finder::extract_all_tags() {
                local cache_folder
                local exit_status

                cache_folder="$(mktemp -d -t shellcheck-docker-tag-finder.XXXXXXXXXX)"

                docker::tag::finder::get_tag_file() { printf '%s/tags.json\n' "$1"; }

                docker::tag::finder::get_api_file() { printf '%s/page-%s.json\n' "$1" "$2"; }

                jq() {
                    case "${*: -1}" in
                        *page-1.json) printf 'tag-1\n' ;;
                        *page-2.json) printf 'tag-2\n' ;;
                        *) printf 'unexpected-jq-call %s\n' "$@" >&2; return 1 ;;
                    esac
                }

                printf '{"results":[{"name":"tag-1"}]}\n' > "${cache_folder}/page-1.json"
                printf '{"results":[{"name":"tag-2"}]}\n' > "${cache_folder}/page-2.json"

                docker::tag::finder::extract_all_tags 'library/busybox' 4 100 "${cache_folder}"
                exit_status=$?

                if [[ -f "${cache_folder}/tags.json" ]]
                then
                    printf 'tag file exists\n'
                    cat "${cache_folder}/tags.json"
                fi

                rm -r "${cache_folder}"

                return "${exit_status}"
            }

            When call wrapper::docker::tag::finder::extract_all_tags
            The status should be success
            The stdout should include 'tag-1'
            The stdout should include 'tag-2'
            The stderr should not include 'unexpected-jq-call'
        End

        It 'returns success and creates an empty tag file when no api file exists'
            wrapper::docker::tag::finder::extract_all_tags() {
                local cache_folder
                local exit_status

                cache_folder="$(mktemp -d -t shellcheck-docker-tag-finder.XXXXXXXXXX)"

                docker::tag::finder::get_tag_file() { printf '%s/%s.json\n' "$1" "${2/\//--}"; }

                docker::tag::finder::get_api_file() { printf '%s/page-%s.json\n' "$1" "$2"; }

                jq() { printf 'jq should not be called\n' >&2; return 1; }

                docker::tag::finder::extract_all_tags 'library/redis' 3 100 "${cache_folder}"
                exit_status=$?

                if [[ -f "${cache_folder}/library--redis.json" ]]
                then
                    printf 'tag file exists\n'
                    if [[ ! -s "${cache_folder}/library--redis.json" ]]
                    then
                        printf 'tag file empty\n'
                    fi
                fi

                rm -r "${cache_folder}"

                return "${exit_status}"
            }

            When call wrapper::docker::tag::finder::extract_all_tags
            The status should be success
            The stdout should include 'tag file exists'
            The stdout should include 'tag file empty'
            The stderr should not include 'jq should not be called'
        End

    End

    # ==========================================================================
    # docker::tag::finder::main
    # ==========================================================================
    Describe 'docker::tag::finder::main'

        It '--help exits with 0 and prints usage'
            When call docker::tag::finder::main --help
            The status should be success
            The stdout should include 'Usage:'
            The stdout should include '<repository>'
            The stderr should be blank
        End

        Describe '--max-pages'

            It 'with no value fails'
                When call docker::tag::finder::main --max-pages
                The status should be failure
                The stdout should be blank
                The stderr should include '--max-pages requires a value'
            End

            It 'with at least one non-digit characters fails'
                When call docker::tag::finder::main --max-pages abc
                The status should be failure
                The stdout should be blank
                The stderr should include '--max-pages must be a positive number'
            End

            It 'with 0 fails'
                When call docker::tag::finder::main --max-pages 0
                The status should be failure
                The stdout should be blank
                The stderr should include '--max-pages must be a positive number'
            End

            It 'with a number above 100 fails'
                When call docker::tag::finder::main --max-pages 101
                The status should be failure
                The stdout should be blank
                The stderr should include '--max-pages must be a number between 1 and 100'
            End

            It 'succeeds when valid'
                docker::tag::finder::cache_folder() { :; }

                docker::tag::finder::retrieve_pages() { :; }

                docker::tag::finder::extract_all_tags() { :; }

                When call docker::tag::finder::main --max-pages 1 busybox
                The status should be success
                The stdout should be blank
                The stderr should not include '--max-pages'
            End

        End

        Describe '--page-size'

            It 'fails when --page-size has no value'
                When call docker::tag::finder::main --page-size
                The status should be failure
                The stdout should be blank
                The stderr should include '--page-size requires a value'
            End

            It 'with at least one non-digit characters fails'
                When call docker::tag::finder::main --page-size abc
                The status should be failure
                The stdout should be blank
                The stderr should include '--page-size must be a positive number'
            End

            It 'with 0 fails'
                When call docker::tag::finder::main --page-size 0
                The status should be failure
                The stdout should be blank
                The stderr should include '--page-size must be a positive number'
            End

            It 'succeeds when valid'
                docker::tag::finder::cache_folder() { :; }

                docker::tag::finder::retrieve_pages() { :; }

                docker::tag::finder::extract_all_tags() { :; }

                When call docker::tag::finder::main --page-size 1 busybox
                The status should be success
                The stdout should be blank
                The stderr should not include '--page-size'
            End

        End

        It 'fails when an unknown option is given'
            When call docker::tag::finder::main --unknown-flag busybox
            The status should be failure
            The stdout should be blank
            The stderr should include 'Unknown option'
        End

        Describe '<repository>'

            It 'is missing'
                When call docker::tag::finder::main
                The status should be failure
                The stdout should include 'Repository is required'
                The stderr should be blank
            End

            It 'is provided more than once'
                When call docker::tag::finder::main alpine busybox
                The status should be failure
                The stdout should be blank
                The stderr should include "Unexpected argument 'busybox': only <repository> is accepted as a positional argument"
            End

            It 'is invalid'
                When call docker::tag::finder::main 'INVALID/REPO-BECAUSE-CAPS'
                The status should be failure
                The stdout should be blank
                The stderr should include 'not a valid repository name'
            End

        End

        Describe 'fails'

            It 'when docker::tag::finder::cache_folder fails'
                docker::tag::finder::cache_folder() { return 1; }

                When call docker::tag::finder::main busybox
                The status should be failure
                The stdout should be blank
                The stderr should be blank
            End

            It 'when docker::tag::finder::retrieve_pages fails'
                docker::tag::finder::cache_folder() { :; }

                docker::tag::finder::retrieve_pages() { return 1; }

                When call docker::tag::finder::main busybox
                The status should be failure
                The stdout should be blank
                The stderr should be blank
            End

            It 'when docker::tag::finder::extract_all_tags fails'
                docker::tag::finder::cache_folder() { :; }

                docker::tag::finder::retrieve_pages() { :; }

                docker::tag::finder::extract_all_tags() { return 1; }

                When call docker::tag::finder::main busybox
                The status should be failure
                The stdout should be blank
                The stderr should be blank
            End

        End

        It 'succeeds for base case'
            docker::tag::finder::cache_folder() { :; }

            docker::tag::finder::retrieve_pages() { :; }

            docker::tag::finder::extract_all_tags() { :; }

            When call docker::tag::finder::main --max-pages 10 --page-size 100 dunglas/frankenphp
            The status should be success
            The stdout should be blank
            The stderr should be blank
        End

    End

End
