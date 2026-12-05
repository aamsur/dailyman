#!/usr/bin/env bash
# Parser functions for PR Reviewer

VALID_OUTPUT_FORMATS="markdown json summary"

usage() {
    echo "Usage: pr-reviewer [--focus AREA] [--context TEXT] [--output markdown|json|summary] PR_URL[|PR_URL...]" >&2
    echo "Example: pr-reviewer 'https://github.com/org/repo/pull/123|https://github.com/org/repo/pull/124'" >&2
}

# Ensure an option has a value: require_value <option> <remaining arg count> <value>
require_value() {
    if [[ "$2" -lt 2 || -z "$3" || "$3" == --* ]]; then
        log_error "Option $1 requires a value"
        usage
        exit 1
    fi
}

# Trim leading/trailing whitespace
trim() {
    local s="$1"
    s="${s#"${s%%[![:space:]]*}"}"
    s="${s%"${s##*[![:space:]]}"}"
    printf '%s' "$s"
}

# Add one URL (after validation) to PR_URLS
add_pr_url() {
    local url
    url=$(trim "$1")
    [[ -z "$url" ]] && return 0

    if [[ "$(detect_platform "$url")" == "unknown" ]]; then
        log_error "Unsupported or invalid PR URL: $url"
        log_error "Supported: https://github.com/OWNER/REPO/pull/N and https://gitlab.com/GROUP/REPO/-/merge_requests/N"
        exit 1
    fi
    PR_URLS+=("$url")
}

# Parse command line arguments
parse_args() {
    PR_URLS=()
    FOCUS=""
    CONTEXT=""
    OUTPUT_FORMAT="markdown"

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --focus)
                require_value "$1" "$#" "${2:-}"
                FOCUS="$2"
                shift 2
                ;;
            --context)
                require_value "$1" "$#" "${2:-}"
                CONTEXT="$2"
                shift 2
                ;;
            --output)
                require_value "$1" "$#" "${2:-}"
                OUTPUT_FORMAT="$2"
                if [[ " $VALID_OUTPUT_FORMATS " != *" $OUTPUT_FORMAT "* ]]; then
                    log_error "Invalid output format: $OUTPUT_FORMAT (must be one of: $VALID_OUTPUT_FORMATS)"
                    exit 1
                fi
                shift 2
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            -*)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
            *)
                # One or more URLs, separated by pipe
                local part
                local -a parts
                IFS='|' read -ra parts <<< "$1"
                for part in "${parts[@]}"; do
                    add_pr_url "$part"
                done
                shift
                ;;
        esac
    done

    if [[ ${#PR_URLS[@]} -eq 0 ]]; then
        log_error "No PR URLs provided"
        usage
        exit 1
    fi

    if [[ ${#PR_URLS[@]} -gt $MAX_PRS ]]; then
        log_error "Maximum $MAX_PRS PRs allowed, got ${#PR_URLS[@]}"
        exit 1
    fi
}

# Detect PR platform from a PR/MR URL (host must match exactly)
detect_platform() {
    local url="$1"

    if [[ "$url" =~ ^https://github\.com/[^/]+/[^/]+/pull/[0-9]+ ]]; then
        echo "github"
    elif [[ "$url" =~ ^https://gitlab\.com/.+/-/merge_requests/[0-9]+ ]]; then
        echo "gitlab"
    else
        echo "unknown"
    fi
}

# Extract repo and PR number from URL; prints "REPO NUMBER"
parse_pr_url() {
    local url="$1"
    local platform="$2"

    case "$platform" in
        github)
            # https://github.com/owner/repo/pull/123
            [[ "$url" =~ ^https://github\.com/([^/]+)/([^/]+)/pull/([0-9]+) ]] || return 1
            echo "${BASH_REMATCH[1]}/${BASH_REMATCH[2]} ${BASH_REMATCH[3]}"
            ;;
        gitlab)
            # https://gitlab.com/group[/subgroup...]/repo/-/merge_requests/123
            [[ "$url" =~ ^https://gitlab\.com/(.+)/-/merge_requests/([0-9]+) ]] || return 1
            echo "${BASH_REMATCH[1]} ${BASH_REMATCH[2]}"
            ;;
        *)
            return 1
            ;;
    esac
}
