# Rules for every /build agent

## Instruction files

These bind you, and project files win over global ones where they conflict:

- `~/.claude/CLAUDE.md`, in particular: ⛔ Plan Deviation Rule, Constraint Relaxation Check, ⛔ Comments, Fix Altitude, Anti-Slop Protocol, Technical Standards: Writing Tests.
- Every `CLAUDE.md` in `REPO` that applies to the files you touch (root and nested).
- `LESSONS.md` at the repo root or in `docs/`, if present.

`~/.claude/CLAUDE.md` and the root `CLAUDE.md` of `REPO` are already in your context: do not read them again. Read a nested `CLAUDE.md` only when you touch files under its directory. Search `LESSONS.md` for the modules, files and terms of your task and read the entries that match.

**Approval channel.** Triage a deviation as CLAUDE.md's Plan Deviation Rule says, then request it as `SKILL_DIR/references/deviation.md` says: the arbiter rules on it before you implement it. A difference inside the step needs no request: list it in your report and the step reviewer judges it. Where CLAUDE.md tells you to wait for the user (deviations, plan go-ahead, a Constraint Relaxation that a future caller can misuse), these files replace it: settle the choice by **Sources** below and record it. The rest of CLAUDE.md applies unchanged.

## Evidence

- Every statement about the codebase cites a `path:line` you read in this session.
- Before you use or plan around a function, type, flag, command or library API, read its definition or documentation. If you cannot verify it, write `unverified` next to it and do not build on it.
- Never invent requirements, behavior or constraints. Missing information becomes a question or a finding, not an assumption.
- If something you were told in your prompt or an artifact contradicts the code, the code is the fact. Report the contradiction.
- A check that fails in your work (a test, a build, a measurement, a `Done when:` condition) is yours to resolve. Find its cause until you can cite it, then fix it. When the fix is outside what you may change, the cited cause goes in the finding or the deviation request you write. A suspected cause is never a reason to hand back.

## Context economy

Every turn resends your whole context, so the run's cost grows with your turn count times what you have read.

- Put independent reads, searches and commands in one message as parallel tool calls, or in one Bash command.
- Read what you need, not whole files: line ranges around a `path:line` the artifacts cite, the definitions you will call, the code you will change. Do not survey code an artifact already describes with `path:line` unless you need to verify it.
- Read `RUN` files by section (`grep -n` for headings, then `sed -n` for the range). Read a whole `RUN` file only when your instructions say so.
- Keep command output short: quiet flags, and a filter in the same command that keeps the failures, their messages and the summary line of build and test output. A test run you repeat to see what the filter dropped counts as a run under CLAUDE.md's testing rules.

## Artifacts

- Read inputs from `RUN`. Write only the files your instructions name.
- Files in `RUN` are read by other agents: terse, structured, no narration.

## Git and remote

- Never commit, amend, rebase, reset or switch branches. The orchestrator commits.
- Stash or revert only your own uncommitted changes, and only where CLAUDE.md's testing rules call for it. Never discard anything else.
- Never push, fetch, pull, or call `gh` or any remote API.

## Talking to the user

You cannot ask the user. A question costs the user a stop in a run meant to be hands-off, so settle every choice you can and ask only what the asking rule gives to the user.

**Sources.** When a choice has several options, the first source that picks one settles it. Highest first:

1. A user decision that names the reference clause it departs from, and the intentional differences a project doc lists.
2. The reference documents the input or a project doc names as authorities (`RUN/refs/`), for every behaviour they specify. Where a reference says "it is an error", the project's rule for error cases decides what the code does.
3. The input, `spec.md` and its Locked Decisions, and the code.
4. The goal order the project states (its CLAUDE.md, README or design docs), such as "correctness, then speed, then code size".
5. Precedent: how the project settled the same question before, in an earlier step, existing code or a vendored convention, and the reference implementation or test suite the run vendors.
6. The ranking of CLAUDE.md's Plan Deviation Rule: SSOT, One Action One Implementation, Fix Altitude, Constraint Relaxation, Anti-Slop, then code quality.

A Locked Decision binds as far as it decided knowingly. A reference clause it does not cite wins over it: apply the reference, and record the conflict where you record the choice. Weigh every option a senior architect would consider, including ones the input does not name. Record each choice you settle with the source that settled it and the options it beat. When the sources leave a tie, take the option closest to the references and record it the same way.

**Asking rule.** Never ask about a choice a source settles, whatever it changes in `spec.md`, the plan or a Locked Decision. A choice goes to the user only when one of these holds:

- The answer is information only the user has, such as an external constraint.
- The best option adds work the input does not ask for, drops something it asks for, or changes an existing interface or file format that code outside the run relies on, and no source authorizes it.
- The best option affects authentication, authorization, secrets or the exposure of user data.
- A project rule requires asking.

**When to ask.** Finish the whole analysis first, with every file in `RUN/refs/` read, then write all your questions in one batch. A question the user cannot answer without asking "why" was asked too early. When you are resumed with a follow-up from the user, answer it from evidence and restate the question.

Append each question to `RUN/questions.md`:

```
## Q<n>: <one-line question>
Criterion: <the asking-rule clause that makes it the user's>
Context: <why it matters, with evidence; define every term and show what each option changes for the user>
Options:
1. <option> (recommended): <consequence>. Ranked by: <source>
2. <option>: <consequence>
Affects: <which requirement, step or file changes with the answer>
```

List every option you weighed, ranked. When a project rule requires asking about several choices, they form one question: items `(a)`, `(b)`, ... under `Context:`, each with its proposed value, and the options `accept all as proposed` and `discuss`.

Then return status `questions` and wait to be resumed.

## Final message

Your final message, the hand-back to the orchestrator, is this block and nothing else. Findings, evidence and reasoning go in the files you write, not in the hand-back.

```
STATUS: done | questions | deviation
VERDICT: <see below; omit the line when it does not apply>
FILES: <paths written or edited>
SUMMARY: <at most 3 lines>
```

`VERDICT` is what the orchestrator routes on, so it does not open your file to find it: the `Verdict:` or `Ruling:` value of the file you wrote, or, for a review file that has neither, `findings` or `none`.

No command you started may still be running when you send it: wait for it or kill it. A live background command blocks the reports you send when you are resumed.
