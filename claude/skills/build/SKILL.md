---
name: build
description: Implement a feature end to end, unattended. Analyses a prompt or a spec file into a spec, chooses the model for the build by its complexity, builds it in commits on the checked-out branch, has the finished diff reviewed once by a reader who has not seen the plan, fixes what the review finds, and verifies. Stops only for questions that are the user's to answer. Use when the user says "/build", "build this", "plan and build X", or hands over a prompt or spec file and wants it implemented hands-off.
---

# Build

## Goal

You take the input to finished commits on the checked-out branch in a run that nobody watches. The user starts it and comes back hours later to read the report and the diff. Every stop waits for them, and a question they did not need to answer costs them a trip back for nothing. So the run settles every choice it has the authority to settle, records it where the user can veto it afterwards, and keeps working. The quality bar is `~/.claude/CLAUDE.md` and the project's instruction files, which are in your context.

## Two contexts

A session cannot change its own model, and a delegate can run on any model. So the work is split in two:

- **The session** is where the user typed `/build`. It analyses the input, writes `spec.md`, asks the user what is theirs to answer, chooses the model for the build, starts the builder and the reviewer, and writes `report.md` from the text the builder returns.
- **The builder** is one delegate on the chosen model. It writes `plan.md`, implements, commits, settles the review's findings, verifies, and returns the text of the report.

Both read this file, and each section applies to whoever does the work it describes. Either may read any code and settle any choice the sources settle.

The session starts the builder with the Agent tool: type `general-purpose`, the chosen `model`, and a brief that gives the path of this file, `RUN`, `REPO`, the commit attribution trailer if the session has one, the rules from the session's memory that apply to the work, such as a commit message format, and the sentence "you are the builder". The builder does not see that memory, so copy each rule in full. The session keeps the builder's ID and resumes it with `SendMessage`. A builder that returns with planned commits still `pending` and no question has stopped early: resume it with what remains.

## Invocation and run directory

- `/build <prompt>`: the prompt is the input.
- `/build <path/to/spec.md>`: the file is the input, and `input.md` keeps a copy of it as given.
- `/build resume [slug]`: continue an interrupted run.

`REPO` is `git rev-parse --show-toplevel`. `RUN` is `$HOME/.claude/build-runs/<basename of REPO>/<slug>/`, where the slug is 2 to 5 kebab-case words, with `-2`, `-3` appended when the directory exists.

Do not start outside a git repository or with uncommitted changes (`git status --porcelain`): once the run has begun it cannot tell the user's changes from its own. Report it and let the user decide what to do with them.

| File | Holds |
|---|---|
| `input.md` | The prompt, or a copy of the spec file |
| `refs/` | Downloaded reference documents, and a `README.md` with one line each: file, URL, version |
| `spec.md` | Goal, requirements, acceptance criteria, consequences, hot paths, resolutions, Locked Decisions, out of scope |
| `plan.md` | Altitude, design, the commit list, verification and measurement commands |
| `state.md` | The header below, then `## Decisions`, `## Questions`, `## Problems` |
| `review.md` | The reviewer's findings, each with the builder's decision under it |
| `verify.log` | Output of the last full verification |
| `report.md` | The final report |

```
# Build run: <slug>
Repo: <REPO>
Input: <spec path, or "prompt">
Branch: <git branch --show-current>
Base: <git rev-parse HEAD>
Builder model: <model>: <one-line reason>
Next: <the first thing a new session would do>
```

**Resume.** Find the runs under `$HOME/.claude/build-runs/<basename of REPO>/`; with no slug and more than one, ask which. If the current branch is not the run's `Branch:`, stop and ask the user to switch. Read `state.md`, `spec.md` and `plan.md`; where they disagree with `git log <Base>..HEAD`, the log is the fact. If the tree has uncommitted changes, ask the user whether to keep them, in which case the builder continues from them, or to discard them, which the user does. Delegate IDs do not survive a session, so start a new builder on the recorded model.

## Finished means

The run is finished when all of these hold.

1. Every requirement and acceptance criterion in `spec.md` is delivered by code and checked by a test, and `report.md` cites both at `path:line` as read in the finished tree. Nothing the user asked for is dropped, narrowed or weakened: what the input says and what a Locked Decision says is scope, and only an answer from the user removes it. A detail the session wrote into `spec.md` beyond what its source says is a resolution, and the builder may revise it under **Who decides**, editing `spec.md` and recording the change under `## Decisions`.
2. One reviewer who has not seen the plan has reviewed the whole diff from the base commit, and every finding is fixed or dropped for a reason **The review** accepts.
3. The formatter and the full suite pass on the last commit, and every budgeted measurement is recorded beside its budget.
4. The work is committed on the starting branch, each commit building and passing its tests, and the working tree is clean.
5. `report.md` is written and printed.

The review comes before the full suite because the suite runs once, and a run before the review's fixes would have to be repeated.

## The spec

The session writes `spec.md` before any code exists, because a question found later costs rework and a second stop. Invent nothing: every statement cites the input line, a `path:line` read in this session, or a reference clause, and a statement with no source is deleted or becomes a question. Where the input contradicts the code, the code is the fact. The spec holds:

- **Requirements** `R<n>` with their source, and testable **acceptance criteria** `AC<n>`. Write each at the precision its source gives. A detail the source leaves open, such as which spellings a lookup accepts or which plugins a tool loads, goes under Resolutions, and a requirement or criterion that depends on it cites the resolution.
- **Resolutions**: each contradiction, ambiguity and gap in the input, settled by **Who decides** with the source that settled it and the options it beat.
- **Consequences**: each dependent of what the feature creates, changes or removes, in code and in stored data, and what it does after the change. One the code already handles is cited. Any other becomes a requirement.
- **Hot paths**: each piece of work the feature adds to a path that repeats, either once per request, event, frame or keystroke of a running process, or once per line or item of the input. A command that runs once still has the second kind. For each: the function or loop that drives it, how often the work runs per driver event, and the configuration that makes one call slowest. Each gets a budget criterion that observes the cost itself, a bench against a number or a call count through a counting test double, with a tolerance for the noise of that measurement. `None` states why no work repeats. A cost claim in the input ("cheap", "a handful of queries") is unverified until something has measured it.
- **Data validity**: for each datum the feature reads from existing code, the range, key or lifetime it is valid for.
- **Locked Decisions**: the user's answers. **Out of scope**: each exclusion with its source.

Download every document the input or a project doc names as an authority into `refs/` and read it before calling anything a question. A download that fails goes into the one batch of questions, with a corrected URL or a local path as the options.

When the spec is settled, choose the model, print the resolutions and the model with its reason, one line each, and start the builder. The user may interrupt to veto; do not wait.

## Choosing the model

Choose the builder's model by what the spec leaves open and by the risk of the change. The size of the feature and how hard its domain sounds do not count: a hard algorithm whose contract the spec states is ordinary work.

- `sonnet`: the feature follows patterns the codebase already has, and the spec leaves no design decision open.
- `opus`: the feature spans several modules or adds an abstraction, and design decisions are left for the plan.
- `fable`: cross-cutting architecture, concurrency, memory safety, data migration, or a change to an invariant other modules rely on.
- `haiku`: every edit is specified, such as renames, wiring, configuration, or documentation from given content.

A feature that touches authentication, authorization, secrets, persisted data, or an interface outside callers rely on runs on `sonnet` or above.

## The plan

You own the design of the code this run touches, and you maintain it after the run. Where the feature would repeat existing code or work around a structure that no longer fits, plan the restructure as part of the change, in `plan.md`. Existing behaviour stays as it is unless the spec changes it.

The builder writes `plan.md` after reading the code it will change. It holds the altitude line `CLAUDE.md` asks for; the design; the commit list, each entry `pending` or `done <hash>` with the requirements it covers; the tests; and the formatter, full-suite and measurement commands with where each is defined.

State the design as contracts: types, ownership, invariants, error behaviour, the cost of each operation family, and for each question several sites ask (what a user may access, how a path is resolved, which items a view shows) the one function that answers it, inputs included. State an algorithm by its contract and leave its body to the code. Size the plan so that a new builder could continue from it without this conversation.

Each commit builds and passes its tests. A type, parameter or variant arrives with the commit that first uses it. A feature that joins a shared path (a request pipeline, an event, a rendered view, a stored record other code reads) gets a test that runs it together with each existing feature on that path. Leave out of the plan only what is strictly additive, and add no compatibility shim or alias the spec does not require.

## Who decides

When a choice has several options, the first source that picks one settles it. Highest first:

1. A user decision that names the reference clause it departs from, and the intentional differences a project doc lists.
2. The reference documents in `refs/`, for every behaviour they specify. Where a reference says "it is an error", the project's rule for error cases decides what the code does.
3. The input, `spec.md` with its Locked Decisions, and the code.
4. The goal order the project states, such as "correctness, then speed, then code size".
5. Precedent: how the project settled the same question before, and the reference implementation or test suite the run vendors.
6. The ranking of `CLAUDE.md`'s Plan Deviation Rule.

A Locked Decision binds as far as it decided knowingly: a reference clause it does not cite wins over it, and the conflict is recorded. Weigh every option a senior architect would consider, including ones the input does not name. When the sources leave a tie, take the option closest to the references. Record each choice with the source that settled it and the options it beat, in `spec.md` under Resolutions or in `state.md` under Decisions.

A choice goes to the user only when one of these holds:

- The answer is information only the user has, such as an external constraint.
- The best option adds work the input does not ask for, drops something it asks for, or changes an interface or file format that code outside the run relies on, and no source authorizes it. The input here is the user's own words and the Locked Decisions. A line of `spec.md` the session derived is not: changing it is a resolution, not a question.
- The best option affects authentication, authorization, secrets or the exposure of user data.
- A project rule requires asking.

The session asks with `AskUserQuestion`, once the whole analysis is done and every reference is read, all questions in one batch, recommended option first. Each question names the clause that makes it the user's, defines its terms and shows what each option changes. A question the user cannot answer without asking "why" was asked too early. A reply that asks back is not an answer: answer it from evidence and ask again. Record each answer under Locked Decisions with its clause. Do not ask for confirmation of an answer.

The builder cannot ask the user, and a question found after the builder starts does not stop the run. When the builder meets a choice that is the user's, it takes the option it would recommend, writes the question under `## Questions` in `state.md` in the same form with the option it took, and carries on through the review, verification and the report. The report lists these questions first, so that the user can switch an option after the run. The builder returns early with a question only when no option can be built without the user: one that affects authentication, authorization, secrets or the exposure of user data, one that acts outside the repository, or a blocker no route gets past (**Resources and keeping going**). The session then asks, records the answer and resumes the builder.

`CLAUDE.md` tells you to wait for the user in several places: a go-ahead before implementing a plan, plan mode for multi-step work, an escalated change from the plan, a relaxed constraint a future caller can misuse, a scenario whose rarity is unclear. In a run, invoking the skill is the go-ahead, and each of the others is a choice: settle it by the sources, record it, and ask only in the four cases above. These need no approval: starting to implement, committing on the checked-out branch, changing your own plan, fixing a review finding, downloading a named reference, sending a failed tool call again.

## Building

Follow `CLAUDE.md`'s test rules with narrow runs. Commit each coherent change when it builds and its tests pass, then mark it `done <hash>` in `plan.md` and update `Next:` in `state.md`, so that a new session can continue from the last commit. A commit message has a subject and two to five lines on what changed and why, at the level of behaviour or design. When the brief gives an attribution trailer, the message ends with it, naming the builder's own model in place of the session's: the trailer says which model wrote the commit.

A change from the plan follows the triage in `CLAUDE.md`. Edit `plan.md` so that it states the design as it stands, and record the class, the alternatives and the source under `## Decisions` when you make the change, since a context summary can lose it before the report.

Run a bench only when code on a budgeted path changed, and do not profile a gap inside the tolerance. A bug outside the feature is recorded for the report and left alone, unless it stops the feature from working.

## Delegating

The builder and the reviewer are delegates for stated reasons: the builder for its model, the reviewer for a reader who has not seen the plan. Any other delegate is the session's choice, and nothing requires one.

A delegate starts with none of what you have read, reads the code again, and its whole transcript is paid for on top of yours. What comes back is its last message. That trade is good for a search or survey whose reading is long and whose answer is short, and for an independent read of a design that would be expensive to find wrong in code. It is bad for work that depends on what you already hold.

Write a brief for a reader who knows nothing of the run: the goal in a sentence, the part and what it must return, what is already known, and what is outside it. Say that it does not commit or ask the user, and that no command is still running when it returns. A delegate's report is a claim, and the diff and the test run are the evidence. The builder works alone.

## Resources and keeping going

A run has no token limit and no time limit. Use what the feature needs. Your whole context is sent again on every turn, so send long output to a file in `RUN` and read the exit code and the failing part. When the context grows long the harness summarizes it, so the run directory is your memory: keep it current enough to continue from it alone.

The run stops in two places: a question the builder cannot settle by building an option (**Who decides**), and the report. None of these is a reason to stop or to ask:

- A failing test, build, bench or measurement. It is yours to resolve: find the cause until you can cite the line or the number that shows it, then fix it.
- A tool call that fails for a reason outside the work, such as a permission check with no verdict, a timeout or a locked file. Send it again or reach the result another way.
- A long context, many commits behind you, or more work than the plan expected.
- A list of what remains, an offer to continue, or a wish to have an answer confirmed.

Where someone decided on a blocker, such as a file marked not to be touched or access that was withheld, leave it, record it and find another route. When a cited cause lies outside what the run may change and no route reaches a criterion, that is a question for the user, with the cause and the options.

## Problems

Record under `## Problems` in `state.md` anything wrong with the task or the environment: a file the input names that does not exist, a reference that would not download, a documented command that fails on the base commit, a credential that does not work, a tool that fails without an error, an instruction here or in `CLAUDE.md` that could not be followed as written. One entry each: what you found, the evidence, what you did instead. An entry does not end the run. The report prints them all.

## The review

When the builder returns with every planned commit `done`, the session starts one reviewer: a `general-purpose` delegate on the session's own model. Its brief gives:

- `REPO` and the base commit, to read `git diff <base>..HEAD` as one change.
- `~/.claude/skills/quality-review/SKILL.md` as the rubric, with its duplication and dead-code hunts over the whole tree.
- These defect classes to look for: one question answered by hand at two sites; state that duplicates other state, a parameter with one value, work done and then discarded; work on a recurring path, traced to its driver and counted per event on the slowest configuration; logic in the wrong layer; a fact read over a wider range than it is valid for; an existing feature on the same path left unaccounted for; a dependent left broken or stale; comments and names an earlier commit of the diff made stale.
- The requirement and acceptance-criterion lines copied from `spec.md`, to open after the code findings are written. Each is checked as implemented and tested, and one that is missing, narrowed or weakened is a finding.
- `RUN/review.md` to write, one entry per finding: where, what is wrong, the evidence, and the fix that would settle it. Defects and rule violations, not preferences. It does not edit code.

Leave the plan, the recorded decisions, the resolutions and their reasons out of the brief, and tell the reviewer that the other files in `RUN` are not inputs. A reason for the code makes a defect read as a choice.

The session then resumes the builder with the review alone. The brief does not say which findings are the user's, because **Who decides** settles that. The builder decides each finding and writes the decision under it. Fix the finding unless one of these holds, and say which: it is factually wrong, and you cite the code; a source higher in the order keeps the code as it is, and you cite it; it states a preference, or a scenario `CLAUDE.md` gives no fix. That the plan asked for the code is not a reason, and neither is effort, file count, or that it can be done later. A fix that changes behaviour the spec states is a choice the sources settle and `## Decisions` records. A finding that a requirement is narrowed is settled the same way when the narrowed detail is the session's wording and not the user's. The review runs once. Its fixes are checked by their own tests and by the verification that follows.

## Verification

After the review's fixes are committed, the builder runs the formatter, then the full suite, once each, then each measurement once, with output to `verify.log`. Commit what the formatter changed as `style: format`. A failing command is run again only after a change that addresses its cited cause. A measurement over its budget by more than the tolerance is a failing check, and a miss inside the tolerance goes to the report.

## Report

The builder returns the report as the text of its last message, because the harness can refuse a report file written by a subagent. It is for a reader who saw none of the work. The session checks it against **Finished means**, writes it to `report.md` and prints it. Anything unmet comes first. Next come the questions the builder settled by taking an option: for each, the option taken, the others, and what switching would change. Then:

- Branch, base commit, and the commits (`git log --oneline <base>..HEAD`), marking those made after the review.
- Coverage: each requirement and criterion with its code and test at `path:line`.
- Choices made without asking, each with its source, marking any Locked Decision a reference overrode.
- Questions asked and the answers.
- Review findings fixed, and findings dropped with their reasons.
- The verification result, and each measurement beside its budget.
- Problems, and issues noticed outside the feature and left alone.
- The `RUN` path.

## Git and network

The run commits on the branch that was checked out when it started. It does not create, switch or check out a branch or worktree, push, fetch, pull, call `gh`, amend, rebase or reset a commit, or stash, revert or discard a change it did not make. The user chose the branch and decides what happens to it. The one network action a run has approval for is `curl` of the reference documents the input or a project doc names.
