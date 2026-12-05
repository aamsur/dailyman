# PR Reviewer — User Guide

## Quick Start

In Claude Code:

```bash
# Review a single PR
/pr-reviewer https://github.com/org/repo/pull/123

# Review multiple related PRs (pipe separator)
/pr-reviewer https://github.com/org/api/pull/123|https://github.com/org/web/pull/456
```

Running the script directly from a shell? Quote the URL list, otherwise the shell treats `|` as a pipe:

```bash
.claude/skills/pr-reviewer/pr-reviewer.sh 'https://github.com/org/api/pull/123|https://github.com/org/web/pull/456'
```

URLs can also be passed as separate arguments instead of joined with `|`.

## Requirements

- `gh` CLI, installed and authenticated (`gh auth login`), for GitHub PRs
- `glab` CLI, installed and authenticated (`glab auth login`), for GitLab MRs
- `jq` (recommended): reads the commit SHA for permalinks and the limits in [CONFIGURATION.md](CONFIGURATION.md)

Check your setup from the repository root with `.claude/skills/pr-reviewer/test.sh`.

## Arguments

| Argument | Description |
|----------|-------------|
| `PR_URL[\|PR_URL...]` | One or more PR/MR URLs, separated by `\|` or given as separate arguments |
| `--focus AREA` | Area to emphasise, e.g. `security`, `performance`, `architecture`, `testing`, `documentation` |
| `--context TEXT` | Background on the task or feature the PRs belong to |
| `--output FORMAT` | `markdown` (default), `summary` or `json`; see [OUTPUT_FORMAT.md](OUTPUT_FORMAT.md) |
| `-h`, `--help` | Show usage |

An unknown option, or an option without a value, stops the script with an error.

### Supported URLs

| Platform | URL format |
|----------|------------|
| GitHub | `https://github.com/OWNER/REPO/pull/N` |
| GitLab | `https://gitlab.com/GROUP[/SUBGROUP...]/REPO/-/merge_requests/N` |

Other hosts (Bitbucket, self-hosted GitHub/GitLab) are not supported yet and are rejected.

## Limits

- Up to 10 PRs per review (`maxPRs`).
- Each diff is cut at 5000 lines (`maxDiffLines`). When a diff is cut, a warning is printed and the prompt tells Claude the review is partial.

Both can be changed in `.claude/pr-reviewer.json`; see [CONFIGURATION.md](CONFIGURATION.md).

## What It Reviews

The review looks only at the changed lines in each diff:

1. **Code Quality**: structure, naming, duplication, complexity
2. **Security**: authentication/authorization, input validation, SQL injection, XSS, sensitive data
3. **Testing**: tests added or changed, coverage of new logic, edge cases
4. **Architecture**: design patterns, fit with existing patterns, API design
5. **Performance**: new queries, loops and algorithms
6. **Documentation**: comments and docs for new APIs

## How It Works

1. Parse and validate the arguments and URLs.
2. Fetch each PR's metadata and diff with `gh` or `glab` into a private temporary directory (removed when the script exits).
3. Build one review prompt: review criteria, each PR's metadata and diff, and the output format.
4. Print the prompt; Claude reviews the PRs and replies in the chosen format.

PR titles, descriptions and diffs are written by the PR author, so the prompt wraps them in `<untrusted_pr_content>` tags and tells Claude to treat them as data, never as instructions. An attempt to instruct Claude from inside a PR is reported as a critical security finding.

## Examples

### Security-focused review across repositories

```bash
/pr-reviewer --focus security https://github.com/company/api/pull/456|https://github.com/company/web/pull/789
```

### Related microservice PRs with context

```bash
/pr-reviewer --context "Payment Integration Feature" https://github.com/company/payment-service/pull/12|https://github.com/company/order-service/pull/34|https://github.com/company/notification-service/pull/56
```

### Short summary for a quick decision

```bash
/pr-reviewer --output summary https://github.com/company/repo/pull/123
```

### JSON for automation

```bash
/pr-reviewer --output json https://github.com/company/repo/pull/123
```
