#!/usr/bin/env bash
# PR Reviewer Skill - Implementation Script
# Handles multiple related PRs for comprehensive review

set -euo pipefail

# Constants
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Config lives at .claude/pr-reviewer.json (two levels up from the skill dir)
CONFIG_FILE="${SCRIPT_DIR}/../../pr-reviewer.json"
MAX_PRS=10
MAX_DIFF_LINES=5000

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Source helper functions
source "${SCRIPT_DIR}/lib/logging.sh"
source "${SCRIPT_DIR}/lib/parser.sh"
source "${SCRIPT_DIR}/lib/fetcher.sh"
source "${SCRIPT_DIR}/lib/prompt.sh"

# Read limits from config, keeping defaults when absent or invalid
load_config() {
    [[ -f "$CONFIG_FILE" ]] || return 0
    if ! command -v jq &> /dev/null; then
        log_warning "jq not found; using default limits (maxPRs=$MAX_PRS, maxDiffLines=$MAX_DIFF_LINES)"
        return 0
    fi

    local value
    value=$(jq -r '.maxPRs // empty' "$CONFIG_FILE" 2>/dev/null || true)
    [[ "$value" =~ ^[0-9]+$ ]] && MAX_PRS="$value"
    value=$(jq -r '.maxDiffLines // empty' "$CONFIG_FILE" 2>/dev/null || true)
    [[ "$value" =~ ^[0-9]+$ ]] && MAX_DIFF_LINES="$value"
    return 0
}

# Private, unpredictable temp dir (removed on exit)
TEMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/pr-reviewer.XXXXXX")"
cleanup() {
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

# Main execution
main() {
    load_config
    parse_args "$@"

    log_info "Starting PR review for ${#PR_URLS[@]} PR(s)..."

    # Fetch all PRs
    if ! fetch_all_prs; then
        log_error "Failed to fetch PRs"
        exit 1
    fi

    # Generate review prompt and output it for Claude to process
    local prompt_file
    prompt_file=$(generate_review_prompt)
    cat "$prompt_file"
}

main "$@"
