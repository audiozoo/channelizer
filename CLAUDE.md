# Channelizer Project — Claude Instructions

## Git & GitHub Workflow

This project uses Git for version control with all work pushed to GitHub so we never lose progress and can revert at any time.

### Rules (always follow these)

- **After every meaningful unit of work** — new file, feature, fix, refactor — commit and push to GitHub.
- Write clean, descriptive commit messages: one short summary line (≤72 chars), imperative mood ("Add X", "Fix Y", "Refactor Z"), no trailing period.
- Never let significant work sit uncommitted. When in doubt, commit.
- Push to `origin main` after every commit so the remote always reflects local state.
- Do not amend published commits. Create a new commit instead.

### Commit message format

```
<Short summary in imperative mood>

<Optional body: what changed and why, if non-obvious>

Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>
```

### Workflow per task

1. Do the work.
2. Stage relevant files (`git add <files>` — never `git add -A` blindly).
3. Commit with a clean message.
4. Push: `git push origin main`.

### Remote

- GitHub repo: https://github.com/audiozoo/channelizer
- Default branch: `main`
