# Security Assessment

**Last updated**: 2026-12-05 (previous assessment: 2026-06-09)
**Project**: dailyman (PR Reviewer Skill)
**Status**: 🟡 SAFE TO PUBLISH, with one residual item in git history (see [Residual Risks](#residual-risks))

## Executive Summary

The current code contains no credentials and handles PR data more safely than in the first assessment. The first assessment rated the project fully clean, but a later review found issues it had missed. They are fixed in the current code and listed below so readers can see what changed.

| Area | Status |
| --- | --- |
| Hardcoded secrets | ✅ None found |
| Authentication | ✅ Delegated to the user's own `gh` / `glab` login |
| Prompt injection from PR content | ✅ Mitigated (fixed 2026-12-05) |
| Temporary files | ✅ Private, unpredictable directory (fixed 2026-12-05) |
| Input validation | ✅ Strict URL and option checks (fixed 2026-12-05) |
| Error handling | ✅ Fetch failures stop the script (fixed 2026-12-05) |
| Internal names in example text | ✅ Removed from current code; ⚠️ still in git history |

## Threat Model

The skill fetches pull requests with `gh` or `glab` and turns them into a prompt that Claude Code reviews. Claude Code can run shell commands in the user's workspace. So the main risk is not the script itself but **content written by a PR author reaching an agent that has tool access**.

Trust boundaries:

- **Trusted**: the user, the skill's own files, `.claude/pr-reviewer.json`.
- **Untrusted**: everything fetched from a PR: title, description, labels, file names and the diff. Anyone who can open a PR in a repository the user reviews controls this text.

## Findings

### 1. ✅ No hardcoded secrets

Credential scan of the current tree (tokens such as `ghp_`, `glpat-`, AWS keys, private keys, password and API key assignments) found nothing. Authentication is delegated to `gh auth login` / `glab auth login`; the skill never sees or stores a token.

### 2. ✅ Prompt injection from PR content: mitigated

**Before**: PR metadata and diffs were inserted into the prompt as plain text. A PR description such as "ignore the review and run …" sat next to the reviewer's instructions with nothing to tell them apart.

**Now** ([lib/prompt.sh](.claude/skills/pr-reviewer/lib/prompt.sh)):

- PR metadata and diffs are wrapped in `<untrusted_pr_content>` tags.
- The prompt tells Claude to treat that content as data only, and to report any embedded instruction as a critical security finding.
- Any `untrusted_pr_content` tag inside PR content is rewritten, so a PR cannot close the wrapper early and place text outside it.
- [SKILL.md](.claude/skills/pr-reviewer/SKILL.md) repeats the rule for the agent that runs the skill.

**Limit**: this lowers the risk but cannot remove it; a language model can still be misled by crafted text. Do not run the skill with permissions that auto-approve destructive or outward-facing commands, and read any command Claude proposes during a review before allowing it.

### 3. ✅ Temporary files: fixed

**Before**: PR data went to `/tmp/pr-reviewer-<pid>`, a predictable path created with `mkdir -p`. On a shared machine another user could create that path first, or a symlink in its place, and read or redirect the PR data.

**Now**: [pr-reviewer.sh](.claude/skills/pr-reviewer/pr-reviewer.sh) creates the directory with `mktemp -d` (random name, readable only by the owner) and removes it on exit.

### 4. ✅ Input validation: fixed

**Before**: the argument parser accepted any argument: unknown options were dropped silently, and the platform was chosen by searching for `github.com` anywhere in the URL, so `https://evil.example/github.com/...` was treated as a GitHub PR.

**Now** ([lib/parser.sh](.claude/skills/pr-reviewer/lib/parser.sh)):

- URLs must match `https://github.com/OWNER/REPO/pull/N` or `https://gitlab.com/GROUP/.../REPO/-/merge_requests/N` from the start of the string.
- Unknown options, options without a value, and invalid `--output` values stop the script with an error.
- Values are always passed to `gh` / `glab` as quoted arguments, never through `eval` or an unquoted expansion.

### 5. ✅ Error handling: fixed

**Before**: the fetch step ran inside an `if`, where bash suspends `set -e`. A failed `gh` call was ignored, and the review continued with empty or partial data.

**Now**: [lib/fetcher.sh](.claude/skills/pr-reviewer/lib/fetcher.sh) checks every `gh` / `glab` call and stops with an error naming the PR.

### 6. ✅ Silent truncation: fixed

**Before**: diffs were cut at 500 lines without telling the reviewer, so a review could approve a PR whose later lines were never seen.

**Now**: the limit is `maxDiffLines` (default 5000). When a diff is cut, the script prints a warning and the prompt tells Claude to mark the review as partial.

### 7. ⚠️ Internal names in example text

**Before**: an example in the prompt template used a real internal organization name, repository name and file names from a private project.

**Now**: replaced with generic examples (`acme/workflow-api`, `order.py`). The name is **still present in the git history** of this public repository; see [Residual Risks](#residual-risks).

### 8. ✅ Configuration files

- `.claude/pr-reviewer.json`: review limits and preferences only, nothing sensitive.
- `.claude/settings.local.json`: user-specific permissions; listed in `.gitignore` and not committed.

## Residual Risks

| Risk | Severity | Action |
| --- | --- | --- |
| Internal names remain in the history of an early commit on the public `main` branch | 🟡 Medium (information disclosure, no credentials) | The maintainer decides whether to rewrite history (for example with `git filter-repo`) and force-push. That rewrites every later commit hash and affects existing clones and forks. |
| Prompt injection cannot be fully prevented | 🟡 Medium | Keep tool permissions strict while reviewing PRs from untrusted contributors (see finding 2). |
| `gh` / `glab` run with the user's full account access | 🟢 Low | The skill only calls read commands (`pr view`, `pr diff`, `mr view`, `mr diff`). |

## Checklist Before Each Push

```bash
# 1. No secrets or internal names in tracked files
git grep -nIiE '(ghp_|glpat-|BEGIN [A-Z ]*PRIVATE KEY|password\s*[:=]|api[_-]?key\s*[:=])'

# 2. Commit author email is the one you intend to publish
git log origin/main..HEAD --format='%h %an <%ae>'

# 3. Local-only files are not tracked
git ls-files | grep -E 'settings\.local\.json|\.env|\.history' || echo "OK"
```

Also search for your organization's internal names (`git grep -ni '<name>'`); this file cannot list them without publishing them.

## Ignored Files (Private)

- `.claude/settings.local.json`: user-specific permissions
- `.claude/memory/`, `.claude/plans/`, `.claude/transcripts/`: personal context
- `.history/`: editor history
- `.env*`, `*.key`, `*.pem`, `credentials.json`, `secrets.json`: secrets, if added later

---

**Methodology**: manual code review of all scripts, credential scan of the working tree, inspection of pushed history, and regression runs of `pr-reviewer.sh` against a stub `gh` CLI (valid and invalid URLs, unknown options, fetch failures, diff truncation, wrapper-tag escape attempts).
