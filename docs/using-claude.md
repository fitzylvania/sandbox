# Using Claude in Our Environment

A practical onboarding guide for developers working with Claude Code in this repository.

> **TL;DR** — You're working with Claude in a **remote, ephemeral cloud environment**. It sets itself up automatically, gives Claude access to Databricks + GitHub + Google Drive + Lucid, and **enforces a few rules with hooks**. The single most important habit: **commit and push your work** — the container is thrown away when the session ends.

---

## 1. What this environment actually is

When you start a session (from the web, app, or a GitHub trigger), you get a **fresh, isolated container** in the cloud — not your laptop:

- The repo is **cloned fresh** each session.
- The container is **reclaimed after inactivity or when the session ends.**
- **Anything not committed and pushed is lost.** There is no "my files are still there tomorrow."

This shapes everything below. Treat each session as disposable and the git remote as the only durable storage.

### The golden rule
> **Commit and push before you walk away.** A `Stop` hook (see §4) checks for uncommitted work every time Claude finishes a turn and will nag if you've left something untracked. Listen to it.

---

## 2. Sessions set themselves up automatically

You don't need to install anything. A **`SessionStart` hook** runs a bootstrap script (`scripts/setup-dbx-ai-dev-kit.sh`) the moment a session begins. It installs the **Databricks AI Dev Kit** and its MCP server into `.ai-dev-kit/` (which is git-ignored and rebuilt every session).

That means by the time you type your first message, Claude can already:

- Query Databricks (SQL warehouses, Unity Catalog, Genie, dashboards)
- Talk to GitHub, Google Drive, and Lucid

If a session ever seems to be missing Databricks tooling, the bootstrap either hasn't finished or failed — just ask Claude to re-run `scripts/setup-dbx-ai-dev-kit.sh`.

---

## 3. What Claude can reach here (MCP servers & skills)

### MCP servers connected in this environment
| Server | What it's for |
|---|---|
| **databricks** | Run SQL, browse Unity Catalog, build AI/BI dashboards, use Genie spaces. Bootstrapped from the AI Dev Kit. |
| **github** | Read/create PRs, review, check CI, browse the repo. *(Scoped to this repository only.)* |
| **Google Drive** | Search and read/write Drive files. |
| **Lucid** | Create and edit diagrams (flowcharts, ERDs, org charts, sequence diagrams). |

> Ask in plain language — "check CI on my PR", "query the sales table in Databricks", "draw a sequence diagram of the auth flow". Claude picks the right tool; you don't need to name it.

### Databricks skills available
This environment ships specialized **skills** (packaged expertise Claude loads on demand). The Databricks ones include:

- **aibi-dashboards** — build/deploy Lakeview AI/BI dashboards (tests every SQL query first)
- **dbsql** — advanced Databricks SQL: materialized views, AI functions, geospatial, pipe syntax
- **genie** — build and query natural-language Genie spaces
- **unity-catalog** — system tables (audit, lineage, billing) and volume file ops
- **metric-views** — governed business metrics (KPIs) in YAML
- **python-sdk** — `databricks-sdk`, Databricks Connect, CLI, REST API
- **config** — switch/inspect workspace profiles
- **docs** — authoritative Databricks documentation lookup

You don't invoke these manually — describe your goal ("build a revenue dashboard", "switch Databricks workspace") and Claude loads the matching skill.

---

## 4. Guardrails are enforced by hooks (not by hoping)

**Hooks** are scripts the harness runs automatically on events. They're deterministic — Claude can't forget or be talked out of them. This repo uses them two ways:

| Hook event | What it does here |
|---|---|
| **`SessionStart`** | Bootstraps the Databricks AI Dev Kit so tooling is ready (§2). |
| **`Stop`** | Runs a git check when Claude finishes a turn and flags **untracked/uncommitted files** so nothing gets stranded in the ephemeral container. |

There's also an **opt-in demo** `PreToolUse` guard at `.claude/hooks/guard-bash.sh` that blocks destructive `rm -rf` commands *before* they run. It's not wired into `settings.json` yet — it's there as a template for adding your own safety rails.

> **Takeaway for you:** if you have a rule that must *always* hold ("never touch production config", "always run the linter", "block force-push"), don't rely on prompting — encode it as a hook. See `.claude/settings.json` for the pattern.

---

## 5. Git workflow

- **Work on a feature branch**, never commit directly to the default branch. Branch names in this setup follow `claude/<short-description>`.
- **Commit with clear messages** describing *why*, not just *what*.
- **Push early, push often** — remember the container is disposable:
  ```
  git push -u origin <your-branch>
  ```
- **PRs are created only when you explicitly ask.** Claude won't open a pull request on its own — say "open a PR" when you're ready.
- Once a PR exists, Claude can **watch it** — auto-responding to review comments and CI failures — if you ask it to.

---

## 6. Getting the most out of Claude

These habits matter more than any single feature:

### Give it context once, not every time — `CLAUDE.md`
A `CLAUDE.md` file (repo root or subfolders) is auto-loaded into every session. Put the things you'd otherwise re-explain: how to run tests/lint/build, conventions, and gotchas. Run `/init` to generate a starter. *(This repo doesn't have one yet — a great first contribution.)*

### Plan before you build (Plan Mode)
For anything non-trivial, use **Plan Mode**: press **`Shift+Tab`** to cycle into it (or start with `--permission-mode plan`). Claude will **research and read code but not edit anything**, then present a plan and stop for your approval. You catch misunderstandings when they cost a paragraph — not 200 lines of wrong code.

### Be specific about "done"
Vague: *"add tests for the parser."*
Better: *"add tests for the parser covering empty input and malformed UTF-8, then run them and show me they pass."*
A verifiable finish line means Claude actually runs and confirms, instead of declaring premature victory.

### Steer early
If Claude heads the wrong way, **interrupt immediately (Esc)** rather than letting it finish. Correcting a wrong turn early is cheap.

### Keep sessions focused
Start a new session (`/clear`) for a genuinely new task. Long, sprawling sessions accumulate dead ends and get less sharp.

### Let it fan out for exploration
For "how does X work?" across unfamiliar code, Claude can spawn parallel search agents that return just the answer instead of flooding the conversation with file dumps.

---

## 7. Quick do / don't

**Do**
- Commit and push before ending a session
- Use Plan Mode for anything non-trivial
- Describe goals in plain language and let Claude pick the tools
- Encode must-always rules as hooks
- Ask Claude to explain how this environment is configured — it can

**Don't**
- Assume files persist between sessions (they don't)
- Commit directly to the default branch
- Expect a PR unless you asked for one
- Hand-install the Databricks kit — the SessionStart hook does it

---

## 8. First-day checklist

- [ ] Start a session and watch the Databricks kit bootstrap complete
- [ ] Ask Claude: *"What MCP servers and skills do I have available?"*
- [ ] Make a small change on a `claude/...` branch, commit, and push
- [ ] Try Plan Mode (`Shift+Tab`) on a small task and approve the plan
- [ ] Skim `.claude/settings.json` and `.claude/hooks/` to see the guardrails
- [ ] Ask Claude to run a simple Databricks query to confirm connectivity

---

## Where to look

| Thing | Location |
|---|---|
| Hook & permission config | `.claude/settings.json` |
| Example guard hook | `.claude/hooks/guard-bash.sh` |
| Environment bootstrap script | `scripts/setup-dbx-ai-dev-kit.sh` |
| MCP server config | `.mcp.json` |
| Databricks kit (auto-built, git-ignored) | `.ai-dev-kit/` |
| Official docs | https://code.claude.com/docs |

*Questions this guide didn't answer? Ask Claude directly — "how is this environment configured?" — it can read the config and explain.*
