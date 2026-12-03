# Deviation protocol

## What counts

A deviation is a change to what other work builds on:

- a type, signature, ownership boundary, funnel or data flow that another step uses;
- adding, dropping or deferring scope;
- a behavior `spec.md` states, or any edit to `spec.md` beyond Locked Decisions.

A deviation gets an entry, and the arbiter rules on it before you implement it.

More work than the plan expected (more files, call sites, tests or functions to write or update) is not a deviation. Follow the plan.

Code the plan prescribes that breaks a CLAUDE.md quality rule is a plan error. That covers a second implementation of one action, state that duplicates other state, work done and then discarded, an uncalled abstraction, and a funnel bypassed by a hand-built input. Fix it as a difference when the fix stays inside the step; otherwise request a change with class `plan is wrong`. Transcribing such code is not following the plan.

Before Phase 5 ends, the plan is not frozen. Changes to it during Phases 2 to 5 are revisions, not deviations. A change to `spec.md` in those phases is still a deviation.

Once the last plan step is committed, `plan.md` and `spec.md` are records of the build, and nothing after that point is a deviation. Post-build findings are settled by **Sources** and the asking rule in `agent-rules.md`, through the arbiter's triage (`SKILL.md` Phase 7).

## Differences inside a step

A change that stays inside the current step and touches nothing the list above names is a difference, not a deviation: a different internal type, data shape, helper, file or test strategy than the step states, or dropping an unused helper or a field that restates another. Make it when the code is equal or better under CLAUDE.md's rules, and list it in your report under `## Differences from the plan`. It gets no entry. The step reviewer judges it on the code. A difference that is a rejected shortcut or worse than the plan becomes a finding whose fix restores the plan. One that turns out to change what other work builds on becomes a finding whose fix is a deviation request.

Choices the plan leaves open are neither deviations nor differences, as long as they stay inside the step's stated behavior and follow CLAUDE.md. Local names, test names and the files tests live in, helpers private to the step, and the internal layout of a function are examples. They need no report line.

## Requesting one

Run `SKILL_DIR/scripts/deviations.sh RUN`: it lists the entries so far, and yours takes the next number. Write `RUN/deviations/D<n>.md`:

```
# D<n>: <title>
Status: pending
Raised by: <role>, phase <p>, step <N or ->
Plan says: <quote from plan.md or spec.md>
Proposed: <the change>
Class: shortcut | plan is wrong
Reason: <the bug, false assumption, plan error or simplification, with path:line evidence>
Altitude: local | end-to-end
Alternatives:
- A: <description>. Against the rules: <SSOT, One Action One Implementation, Fix Altitude, Constraint Relaxation, Anti-Slop>
- B: ...
Chosen: <letter>, because <reason>
Purpose: <for a shortcut: does it make the resulting code smaller or simpler at equal or better quality and correctness, or does it only reduce changes, touch fewer files, save time or reach green sooner? one line>
```

Choose among alternatives as CLAUDE.md's Plan Deviation Rule says; the quickest idea is not the default.

Stop the work that depends on it and return status `deviation`.

## Arbiter procedure

The arbiter applies it to every entry, in order, and stops at the first ruling.

1. **Shortcut.** Apply the shortcut test in CLAUDE.md's Plan Deviation Rule to the resulting code, not the diff. A shortcut that fails it is `REJECTED (shortcut)`: the agent continues with the plan as written, or returns `blocked` if the plan cannot be finished as written. One that passes goes on to step 2.
2. **Evidence.** Read the cited code. If the reason does not hold, the ruling is `REJECTED (unverified)`.
3. **Alternatives.** Add any reasonable alternative the request missed. Describe it as a design: types, ownership, funnels, data flow, invariants. Never as an algorithm body or code. Rank them as CLAUDE.md's Plan Deviation Rule says. If the plan's own approach ranks first, the ruling is `REJECTED (plan is better)`.
4. **Escalation.** The ruling is `ESCALATED` if the top alternative meets the asking rule in `SKILL_DIR/references/agent-rules.md`.
5. Otherwise the ruling is `APPROVED (<letter>)`. When the chosen alternative is one you added, or it changes a type, signature, ownership boundary or data flow that a step whose `Status:` is `pending` uses, run **What to check** of `$HOME/.claude/agents/build-architect.md` on the design as the fold leaves it, and fold what those checks require.

Write the ruling under the entry and set `Status:` to the ruling. An `APPROVED` ruling also folds the entry into the plan (see **Folding**).

```
Ruling: <ruling>
Arbiter: <at most 5 lines of reasoning>
```

For `ESCALATED`, also write the question for the user:

```
Question: <one line>
Criterion: <the escalation criterion the top alternative meets>
Options:
1. <alternative> (recommended): <consequence>
2. <alternative>: <consequence>
```

## Folding

`plan.md` and `spec.md` state the plan as it stands; `RUN/deviations/` is the record of why it changed. Agents that implement or review a step read the plan, not this record. `SKILL_DIR/scripts/deviations.sh RUN` lists every entry with its status; read an entry's file only when you rule on it, fold it, review it, or your prompt names it.

The arbiter folds an approved entry, or the alternative the user chose for an escalated one, before the requesting agent resumes. It edits the frozen artifacts to state the chosen alternative:

- the `## Design` subsections it changes, and the steps it changes whose `Status:` is `pending`, plus the current step; never a `done` step;
- `spec.md`, when the entry changes it;
- the entry's ID added to the `Deviations:` line of each step it edited.

A fold adds no measurement budget.

## After the ruling

- `APPROVED`: run `SKILL_DIR/scripts/step-brief.sh` again, because the brief you read earlier predates the ruling, and implement the chosen alternative as the folded plan states it.
- `REJECTED`: continue with the plan as written.
- `ESCALATED`: wait. You are resumed with the ruling the user's answer settles.
