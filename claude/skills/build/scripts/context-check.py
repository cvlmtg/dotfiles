"""PreToolUse hook of the /build implementer: caps the agent's context.

Reads the hook input on stdin. Once the agent's last request carried more than
LIMIT tokens of context, it denies the tool call with a reason that tells the
agent to write its checkpoint and hand back, so a fresh implementer continues
the work. The agent's transcript is <session>/subagents/agent-<agent_id>.jsonl,
next to the session transcript the input names. A missing transcript exits 2,
which blocks the call and shows the reason.
"""
import json
import os
import sys

LIMIT = 150_000
TAIL_BYTES = 512 * 1024


def transcript_of(hook_input):
    path = hook_input["transcript_path"]
    if "/subagents/" in path:
        return path
    return f"{path[:-len('.jsonl')]}/subagents/agent-{hook_input['agent_id']}.jsonl"


def last_context(path):
    with open(path, "rb") as f:
        f.seek(0, os.SEEK_END)
        f.seek(max(0, f.tell() - TAIL_BYTES))
        lines = f.read().decode("utf-8", "replace").splitlines()
    for line in reversed(lines):
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        usage = (entry.get("message") or {}).get("usage") if entry.get("type") == "assistant" else None
        if usage:
            return (usage.get("input_tokens", 0) + usage.get("cache_creation_input_tokens", 0)
                    + usage.get("cache_read_input_tokens", 0))
    return 0


def main():
    hook_input = json.load(sys.stdin)
    path = transcript_of(hook_input)
    if not os.path.exists(path):
        print(f"context-check: no transcript at {path}", file=sys.stderr)
        sys.exit(2)
    used = last_context(path)
    if used <= LIMIT:
        return
    reason = (f"Context budget reached: {used // 1000}k tokens, over {LIMIT // 1000}k. "
              "Only Write and Edit are allowed now. Finish the edit in progress, write `## Checkpoint` "
              "in your report as your definition says, then return STATUS: continue.")
    json.dump({"hookSpecificOutput": {"hookEventName": "PreToolUse",
                                      "permissionDecision": "deny",
                                      "permissionDecisionReason": reason}}, sys.stdout)


main()
