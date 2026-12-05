#!/usr/bin/env bash
# Fetcher functions for PR Reviewer
#
# Note: these functions run inside `if ! fetch_all_prs`, where `set -e` is
# suspended, so every command that can fail is checked explicitly.

SCRIPT_DIR="${SCRIPT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${SCRIPT_DIR}/lib/github_links.sh"

# Fetch PR metadata and diff using the appropriate CLI
fetch_pr_metadata() {
    local url="$1"
    local platform="$2"
    local pr_dir="$3"

    local parsed repo pr_num
    if ! parsed=$(parse_pr_url "$url" "$platform"); then
        log_error "Could not parse PR URL: $url"
        return 1
    fi
    repo="${parsed% *}"
    pr_num="${parsed##* }"

    log_info "Fetching PR metadata from $platform..."

    case "$platform" in
        github)
            if ! command -v gh &> /dev/null; then
                log_error "gh CLI not found. Install from: https://cli.github.com"
                return 1
            fi

            if ! gh pr view "$pr_num" --repo "$repo" \
                    --json title,body,author,state,labels,files,additions,deletions,changedFiles,headRefOid \
                    > "$pr_dir/metadata.json"; then
                log_error "gh pr view failed for $repo#$pr_num"
                return 1
            fi
            if ! gh pr diff "$pr_num" --repo "$repo" > "$pr_dir/diff.patch"; then
                log_error "gh pr diff failed for $repo#$pr_num"
                return 1
            fi

            # Commit SHA for GitHub permalinks
            local commit_sha="HEAD"
            if command -v jq &> /dev/null; then
                commit_sha=$(jq -r '.headRefOid // "HEAD"' "$pr_dir/metadata.json" 2>/dev/null || echo "HEAD")
            fi
            echo "$commit_sha" > "$pr_dir/commit_sha.txt"

            log_success "Fetched GitHub PR #$pr_num from $repo"
            ;;

        gitlab)
            if ! command -v glab &> /dev/null; then
                log_error "glab CLI not found. Install from: https://gitlab.com/gitlab-org/cli"
                return 1
            fi

            if ! glab mr view "$pr_num" --repo "$repo" > "$pr_dir/metadata.txt"; then
                log_error "glab mr view failed for $repo!$pr_num"
                return 1
            fi
            if ! glab mr diff "$pr_num" --repo "$repo" > "$pr_dir/diff.patch"; then
                log_error "glab mr diff failed for $repo!$pr_num"
                return 1
            fi

            log_success "Fetched GitLab MR !$pr_num from $repo"
            ;;

        *)
            log_error "Unsupported platform: $platform"
            return 1
            ;;
    esac

    echo "$repo" > "$pr_dir/repo.txt"
    echo "$pr_num" > "$pr_dir/pr_num.txt"
}

# Fetch all PRs
fetch_all_prs() {
    local pr_index=0
    local url platform pr_dir

    for url in "${PR_URLS[@]}"; do
        platform=$(detect_platform "$url")
        pr_dir="$TEMP_DIR/pr_$pr_index"

        mkdir -p "$pr_dir" || return 1
        echo "$url" > "$pr_dir/url.txt"
        echo "$platform" > "$pr_dir/platform.txt"

        if ! fetch_pr_metadata "$url" "$platform" "$pr_dir"; then
            log_error "Failed to fetch PR: $url"
            return 1
        fi

        pr_index=$((pr_index + 1))
    done

    log_success "Fetched all ${#PR_URLS[@]} PRs"
}
