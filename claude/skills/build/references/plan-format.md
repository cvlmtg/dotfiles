# Plan format

```
# Plan: <title>

Spec: RUN/spec.md
Fix altitude: end-to-end | local
<if local: the end-to-end alternative declined, which type, boundary or funnel it would change, and why local anyway>

## Context
<why this change, what problem it solves>

## Approach
<the strategy, 2 to 4 sentences>

## Design

### Design 1: <title>
<types, ownership, funnels, invariants, data flow, error handling, and the cost of each operation family (time per call and allocations, on the slowest configuration): only what the steps need, with path:line anchors into existing code. For each question several sites ask, name the one function that answers it and its inputs. State an algorithm by its contract, invariant and termination, not its body. No loop bodies or scratch variables: those are the implementer's.>

### Design 2: ...

## Steps

### Step 1: <title>
- Status: pending
- Tag: mechanical | standard | complex (<reason>)
- Covers: R1, R3, AC2
- Design: 1, 2 | none
- Deviations: none
- Goal: <one sentence>
- Files:
  - `<path>`: <what changes>
- Tests: <each behavior to test: what it asserts, and how the expected value is derived independently of the implementation>
  <or: "behavior-preserving refactor, covered by <existing tests>; no red run">
- Done when: <observable condition>

### Step 2: ...

## Verification
- Formatter: `<command>` (source: path:line)
- Full suite: `<command>` (source: path:line)
- Measurements: `<command>` → AC<n>, budget <number> ± <tolerance> | none (`## Hot paths` in spec.md is `None`)
- Manual checks: <if any>

## Out of scope
<explicit exclusions, each tied to the spec>
```

## Rules

- Every requirement `R<n>` and acceptance criterion `AC<n>` in `spec.md` appears in at least one step's `Covers:`.
- Each step leaves the tree building and its tests passing, and is one coherent commit.
- A step's `Done when:` is a condition the step's own change makes true. A check of what other steps wrote, such as a measuring step or a final test step, is not a step: each step checks its own work, and Phase 8 checks the whole run.
- A step is one coherent change: prefer fewer, larger steps. Merge adjacent steps that change the same module or feature slice when the result is still one commit that builds and passes. Split a step only when it is expected to change more than about 1000 lines, into steps that each build and pass.
- Every entry under `## Hot paths` in `spec.md` is measured by the step that writes the code on that path, against its budget AC on the slowest configuration the spec names, with a bench or a call count through a counting test double. Its command appears under `## Verification` as a `Measurements:` line.
- A step's `Done when:` names a bench only when the step covers a budget AC. A regression check over the project's whole bench table is one `Measurements:` line, run once in Phase 8, never a step condition.
- `## Design` is split into numbered subsections. Each step's `Design:` lists every subsection its implementer needs, because the implementer and the step reviewer read only those subsections and the step itself (`SKILL_DIR/scripts/step-brief.sh`). A step must not depend on plan text outside them.
- `Deviations:` stays `none` when planning. A ruling that edits a step adds the entry ID there (`SKILL_DIR/references/deviation.md`).
- The plan pins what crosses a step or module boundary: types, signatures, funnels, invariants, error behavior, and data shapes another step reads. It leaves to the implementer what stays inside one step: test names and the files tests live in, helpers private to the step, private fields, local names. A pinned internal detail turns every difference into a deviation without making the code better.
- Every type, function or module the plan introduces has a caller within the plan. A step builds only the part of the Design its own code uses: a parameter, variant or field arrives with the step that first reads it or gives it a second value, so no step ships a constant argument, a one-variant wrapper or a dead branch.
- Defer out of the plan only what is strictly additive: a new command, flag or isolated module that can be added later without changing existing data structures, signatures or boundaries. Anything else is implemented now.
- No compatibility shims, deprecated aliases or re-exports unless the spec requires them.
- Steps that write documentation name its audience (end users, learners, source readers) as CLAUDE.md defines them.

## Dispositions

The planner answers every review finding with `applied` or `rejected`. A valid rejection shows the finding is factually wrong, conflicts with a Locked Decision or the spec, or would make the plan worse under CLAUDE.md's rules. Effort, churn, file count, "can be done later", and "out of scope" for a finding about correctness or a CLAUDE.md rule are not valid reasons.

## Tags

The tag picks the implementer's model, so tag by what the plan leaves the implementer to decide and by the risk of the change. Neither the size of the step nor the difficulty of its domain counts: a hard algorithm whose contract, invariant and termination are stated in Design is `standard`.

- `mechanical`: no decisions left. Every edit is specified: renames, wiring, config, documentation from given content.
- `standard`: implements the specified design. Decisions left to the implementer are local: names, test names and placement, helpers private to the step, a function's internal layout, the body of an algorithm whose contract Design states. Keeping an invariant that Design names is part of implementing it.
- `complex`: the step leaves a decision that the plan cannot pin down before the code exists, or it changes a concurrency, memory-safety or persisted-data invariant that other modules rely on. A decision the planner can make goes into Design, not into a `complex` tag.

A `complex` tag names its reason in parentheses: `Tag: complex (<the open decision, or the invariant the step changes>)`.

A step that changes authentication, authorization, secret handling, persisted data, or an interface outside callers rely on is at least `standard`, even when every edit is specified.
