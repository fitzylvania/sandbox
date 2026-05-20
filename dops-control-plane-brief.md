# Data Ops Control Plane — Stack Decision Brief & Information Request

> **Audience:** Claude session running on the user's laptop with access to the full `lhp` (Lakehouse Platform) repository and the target Databricks workspace.
>
> **Purpose:** A remote Claude session (Databricks-hosted, no repo access) drafted a stack recommendation and a list of open questions for the Data Ops Control Plane app. This brief packages both so the laptop session can (a) sanity-check the recommendation against what `lhp` actually provides and (b) gather the concrete inputs needed to start implementation.
>
> **What you (laptop Claude) should do with this:**
> 1. Read the recommendation in §2 and flag anything that doesn't fit what `lhp` and the workspace actually look like.
> 2. Work through the questions in §3 by inspecting the `lhp` repo and the workspace. Run real commands; don't guess.
> 3. Return answers in the structured format suggested in §4 so the remote session can ingest them and produce a concrete DOPS-01 / DOPS-02 implementation plan.
> 4. **Do not pick a different stack or start implementing** — the stack call is the user's, pending your inputs.

---

## 1. Context

We're building an internal **Data Ops Control Plane** app for Databricks — replaces hand-maintained Excel spreadsheets for managing tenants, tenant identifiers, datasets, subscriptions, and parameter overrides, plus embedded operational dashboards. Full epic with all twelve stories (DOPS-01 through DOPS-12) is in Appendix A.

Key facts established in conversation with the user:
- Backing store: Delta tables in `tenant.silver.governance` and `tenant.silver.data_ops`.
- Reference tables in `tenant.silver.refdata`.
- Read-only view `v_subscription_object_status` for DOPS-09.
- Deploy target: Databricks Apps, packaged as a Databricks Asset Bundle (DAB), promoted dev → stage → prod via Bitbucket Pipelines.
- Users: starts with platform/data-ops engineers, expands to **business users** over time.
- Implementation: Claude is doing the bulk of the coding; the user reviews PRs and can "muddle through" TypeScript but is primarily a Python reader.
- **Existing investment:** the user has been building `lhp` (Lakehouse Platform library) in prior sessions. `lhp` already contains modules for the four tenant-domain schemas — **governance, data_ops, security, fin_ops** — including **data classes for every table this app will surface as a form.**

---

## 2. Recommended stack (pending your validation)

**Dash + Dash Mantine Components + Dash AG Grid, importing `lhp` directly. Single Python codebase. Deployed as a Databricks App via DAB.**

### Why this over the alternatives

| Stack | Verdict | Why |
|---|---|---|
| **Dash + Mantine + AG Grid + lhp** | ✅ Recommended | Single language; lhp dataclasses are first-class; real grids / modals / forms; granular callbacks (no full re-runs); polished enough for business users; one deploy unit. |
| **Streamlit + lhp** | ❌ | Whole-script re-runs make forms feel laggy; modals/wizards are workarounds; grids are iframe bolt-ons (aggrid) with visible seams; weak concurrent-edit story; mobile unusable. Wrong tool once business users arrive. |
| **Next.js + shadcn/ui + FastAPI(lhp)** | ❌ | Highest UI ceiling, but forces two type systems (Python dataclasses + TS interfaces) — every lhp schema change must land in both or the frontend silently breaks. The duplication tax outweighs the polish gain at ~50-user scale. |
| **Next.js + shadcn/ui talking direct to warehouse (no Python backend)** | ❌ | Same drift problem, plus we'd reimplement everything `lhp` already does in TS. |

### Stack details

- **Framework:** Dash (latest stable). App Router-equivalent via `dash.register_page`.
- **Components:** Dash Mantine Components (forms, modals, notifications, date pickers, multi-selects, tabs, badges).
- **Grids:** Dash AG Grid (Community edition is sufficient — filter, sort, inline edit, CSV export). Used for all list views (DOPS-03/04/05/06/07/09) and the DOPS-08 override editor.
- **Data access:** `lhp` for typed reads/writes against Delta via SQL warehouse.
- **SQL connection underneath lhp:** assumed to be `databricks-sql-connector` (confirm in §3).
- **Auth:** Databricks App service principal; user identity propagated for dashboard embeds in DOPS-10/11.
- **Packaging:** DAB (`databricks.yml`) with env overrides for dev/stage/prod catalogs and warehouses.
- **CI/CD:** Bitbucket Pipelines step running `databricks bundle deploy`.
- **Theme:** Mantine theme tokens matching Databricks colors; no custom CSS framework needed.

### Known caveats

- Dash on Databricks Apps is supported but less well-documented than Streamlit; expect a few "first one through the wall" moments around app manifest and SP token plumbing.
- Dash AG Grid Community covers what we need; do not depend on Enterprise features.
- Cold starts comparable to Streamlit.

---

## 3. Questions for you to answer from the `lhp` repo and workspace

Group A is the **blocker set** — the remote session can't draft DOPS-02 scaffolding without these. Group B unblocks specific stories. Group C is operational.

### A. `lhp` library shape (blocks all implementation)

**A1. Persistence surface.** Does `lhp` provide repository/CRUD helpers, or are the modules dataclass-only?
- Look for classes named `*Repository`, `*Repo`, `*Dao`, `*Store`, or top-level functions like `list_tenants`, `create_subscription`, etc.
- If repos exist: list the methods exposed for each of the six target tables (`tenant`, `tenant_identifier`, `dataset`, `dataset_object`, `data_subscription`, `data_subscription_object`). Specifically: `list`, `get_by_id`, `create`, `update`, `soft_delete`/`deactivate`, and any bulk methods.
- If no repos: confirm we'll be building the persistence layer in the app on top of raw dataclasses + `databricks-sql-connector`.

**A2. Dataclass framework and validation.** What library backs the dataclasses?
- `dataclasses.dataclass`, `attrs`, `pydantic` v1, `pydantic` v2, or something custom?
- Do the classes carry field-level validators, `__post_init__` checks, or model-level validators?
- Are FK references typed (e.g., `ref_tenant_type_id: int` with a lookup helper) or stringly-typed?

**A3. Install path.** How does an external project consume `lhp`?
- Private PyPI / artifact registry (URL + auth pattern)?
- Git ref in `requirements.txt` / `pyproject.toml`?
- Vendored / monorepo?
- Whatever the answer, give the exact line that should go in the Databricks App's dependency manifest.

**A4. Coverage of DOPS-01.** Has the schema change from DOPS-01 (promoting subscription parameters from `data_subscription_object` up to `data_subscription`) landed in `lhp` yet?
- If yes: list the parameter columns now on `data_subscription`.
- If no: is it imminent, or does this app ship ahead of it? Affects whether we author against the new or old shape.

**A5. Full DDL via dataclasses.** For each of the six target tables, paste (or attach as a file) the current `lhp` dataclass definition with all fields, types, defaults, and any validators. This is the source of truth for every form in the app.

### B. Schema and behavior questions (per-story unblockers)

**B1. Reference tables.** For each of these, list the columns and the current row values:
- `ref_tenant_type`
- `ref_tenant_identifier_type`
- `ref_tenant_id_system`
- `ref_domain`
- `ref_medallion`
- `ref_active_status` (and confirm: is "deactivate" a single status value, or are there multiple inactive states like Archived / Suspended?)
- Any other ref table referenced by the six target tables.

**B2. Subscription tenancy FK.** Does `data_subscription` link to `tenant_id` or `tenant_identifier_id`? DOPS-07's `(tenant_identifier, dataset)` uniqueness constraint implies the latter — confirm from the dataclass / DDL.

**B3. Source system modeling.** DOPS-07 says "select source system" on subscription create. Where does source system come from?
- A reference table (which one)?
- A `tenant_identifier` of a specific `ref_tenant_identifier_type` (e.g., `source_system`)?
- A standalone `source_system` table?

**B4. Subscription parameter shape.** Once you have the answer to A4, also confirm: does the parameter set **vary by source-system type** (file vs JDBC vs API)? If so, how is that modeled — wide nullable columns, a JSON `params` map, polymorphic per-type subtables?

**B5. `v_subscription_object_status` view definition.** Paste the current view DDL. The remote session needs the exact column list and join shape to build DOPS-09.

**B6. Audit columns.** Do the six target tables carry `created_by` / `created_at` / `updated_by` / `updated_at`? If not, are they added as part of DOPS-01 or do we add them here? (Spreadsheet replacement is unconvincing without an audit trail.)

**B7. Concurrency / optimistic locking.** Does `lhp` carry a row version column or use Delta `_commit_version` for conflict detection? Or is last-writer-wins the current convention? Affects the edit-form save flow.

**B8. Downstream impact data.** DOPS-03 and DOPS-04 ask for a read-only "downstream impact" indicator (SP provisioning status, runner consumption). Is there a queryable table/view that exposes this, or would we need to scrape logs / runner state? If queryable, give the table or view name.

### C. Operational / deployment questions

**C1. Authorization model.**
- Is everyone with workspace access a platform admin, or do we need distinct app-level roles (read-only / data-ops-editor / platform-admin)?
- If multi-role, what's the source of truth (UC group membership? a table in `governance`?).
- Does the App SP write on behalf of all users, or does user identity pass through for UC grants?

**C2. Catalog naming across environments.** Is it:
- `tenant.silver.governance` in every env (env separation via workspace), or
- `tenant_dev` / `tenant_stage` / `tenant` (env separation via catalog name), or
- something else?

Affects DAB target overrides in DOPS-12.

**C3. Existing DAB / Bitbucket conventions.** Is there an existing DAB in the `lhp` repo or a sibling repo whose `databricks.yml` shape and Bitbucket pipeline I should mirror? If so, paste the relevant snippets.

**C4. SQL warehouse target.** Should the app point at:
- A serverless warehouse (preferred for bursty CRUD), or
- An existing classic warehouse (which one)?

Confirm name(s) per environment.

**C5. App service principal.** Already provisioned, or part of this work? If existing, give the SP name / application ID and confirm it has read/write on `tenant.silver.governance` + `tenant.silver.data_ops` and read on `tenant.silver.refdata` and any gold view used by DOPS-09.

**C6. Dashboards to embed.** DOPS-10 (Tenant Data Ops) and DOPS-11 (Platform Specification) embeds need specific dashboard IDs or URLs. Provide both, plus confirm the workspace allows iframe embedding (admin setting).

**C7. DOPS-01 migration scope.** Approximately how many existing `data_subscription_object` rows are there, and what fraction have uniform parameters that can be collapsed to subscription-level defaults? Drives migration risk assessment.

**C8. Test / lint conventions.** What's the convention in `lhp` and sibling repos — pytest? ruff? mypy strict? Confirm so the new app's CI mirrors it.

---

## 4. How to return the answers

The remote session will be parsing what you send back. Please reply in this structure (markdown, one section per question):

```markdown
## A1
<answer>

## A2
<answer>

...etc through C8
```

For dataclass dumps (A5), DDL (B5), and conventions (C3), prefer attaching as separate files with clear names (e.g., `lhp-dataclasses-tenant.py`, `v_subscription_object_status.sql`, `existing-databricks-yml.yml`) and referencing them inline.

If any answer is "I checked and it's not there" or "convention doesn't exist yet," say that explicitly — the remote session will then propose one rather than assume.

If your investigation surfaces something the remote session didn't think to ask about but should know (e.g., `lhp` already has a Dash app prototype, or there's a different auth pattern in use), add a `## Notes` section at the end.

---

## Appendix A — Full epic (DOPS-01 through DOPS-12)

The remote session has the full epic text. If you need it for cross-reference, the user has it in their session history; ask them to paste it. Story headings, acceptance criteria, and the suggested phase sequencing all map directly onto the questions above:

- **DOPS-01** → A4, B6, C7
- **DOPS-02** → A1, A2, A3, C2, C4, C5, C8
- **DOPS-03, DOPS-04** → A5 (tenant + tenant_identifier dataclasses), B1, B8, C1
- **DOPS-05, DOPS-06** → A5 (dataset + dataset_object), B1
- **DOPS-07** → A5 (data_subscription), B2, B3, B4
- **DOPS-08** → A5 (data_subscription_object), B4, B7
- **DOPS-09** → B5
- **DOPS-10, DOPS-11** → C6
- **DOPS-12** → C2, C3, C4
