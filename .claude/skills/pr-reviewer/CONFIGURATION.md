# PR Reviewer — Configuration

## Setup

1. Install and log in to the CLI for your platform:

   ```bash
   gh auth login      # GitHub
   glab auth login    # GitLab (optional)
   ```

2. Install `jq` (recommended). Without it the script still runs, but uses the default limits and links to `HEAD` instead of the PR's head commit.
3. From the repository root, run `.claude/skills/pr-reviewer/test.sh` to check the setup.

See [QUICKSTART.md](QUICKSTART.md) for install commands.

## Configuration File

Settings live in `.claude/pr-reviewer.json`.

### Settings the script reads

| Key | Default | Description |
|-----|---------|-------------|
| `maxPRs` | `10` | Maximum number of PRs in one review |
| `maxDiffLines` | `5000` | Lines of each diff included in the prompt; longer diffs are cut and the review is marked partial |

Missing or non-numeric values fall back to the defaults.

```json
{
  "maxPRs": 10,
  "maxDiffLines": 5000
}
```

### Settings not used yet

The current file also contains `defaultFocus`, `autoFetchRelated`, `requireTests`, `securityRules`, `reviewTemplate`, `outputFormat`, `severityLevels`, `integrations` and `enableCrossRepoReview`. The script does not read these yet; they are kept for planned features and have no effect today. Use the `--focus` and `--output` arguments instead (see [GUIDE.md](GUIDE.md)).

## Authentication and Privacy

- No credentials are stored in this repository; `gh` and `glab` use your own login.
- PR data is written to a private temporary directory (created with `mktemp`) and deleted when the script exits.
- Private repositories work as long as your `gh`/`glab` account can read them.
