# PR Reviewer — Output Format

Choose the format with `--output`. The default is `markdown`.

## `markdown` (default)

A full, table-based report:

1. **Executive Summary**: assessment (APPROVE / REQUEST CHANGES / NEEDS DISCUSSION), risk level, issue counts, files and lines changed
2. **Findings Summary**: one row per finding with priority, category, issue, location, impact and recommendation
3. **Detailed Findings**: for each finding, the file, issue, impact, code reference, recommendation and why it matters
4. **Task Accomplishment**: the work each PR appears to complete, inferred from the changes
5. **Cross-PR Analysis** (when there are several PRs): dependencies, conflicts and integration risk
6. **Files Changed**: changes and risk per file
7. **Action Items**: checklist from BLOCKER to OPTIONAL
8. **Review Summary**: merge recommendation, estimated fix time and next steps

## `summary`

A short review for a quick decision: the executive summary, at most five top findings, and a one-sentence merge recommendation.

## `json`

One JSON object, for scripts and automation:

```json
{
  "assessment": "APPROVE | REQUEST_CHANGES | NEEDS_DISCUSSION",
  "risk_level": "low | medium | high | critical",
  "partial_review": false,
  "findings": [
    {
      "severity": "high",
      "category": "security",
      "pr": "https://github.com/org/repo/pull/123",
      "file": "apps/api/auth.py",
      "start_line": 42,
      "end_line": 50,
      "link": "https://github.com/org/repo/blob/<sha>/apps/api/auth.py#L42-L50",
      "issue": "...",
      "impact": "...",
      "recommendation": "..."
    }
  ],
  "tasks": [],
  "cross_pr": [],
  "merge_recommendation": "...",
  "next_steps": []
}
```

`partial_review` is `true` when a diff was cut at `maxDiffLines`.

## Severity Levels

| Level | Meaning |
|-------|---------|
| 🔴 CRITICAL | Must fix before merge: security vulnerabilities, data loss risks |
| 🟠 HIGH | Should fix before merge: bugs, performance or architectural problems |
| 🟡 MEDIUM | Good to fix soon: code quality and maintainability |
| 🟢 LOW | Nice to have: style and minor improvements |

## Clickable Locations

For GitHub PRs, every file location is a permalink to the PR's head commit, for example `[auth.py:42-50](https://github.com/org/repo/blob/<sha>/apps/api/auth.py#L42-L50)`, so a link keeps pointing at the reviewed code after later pushes.

## Truncated Diffs

When a diff is longer than `maxDiffLines`, only the first part is reviewed. The script prints a warning, and the report states that the review is partial. Raise `maxDiffLines` in `.claude/pr-reviewer.json`, or split the PR.
