#!/usr/bin/env python3
"""PreToolUse guard for Bash commands run by Claude Code.

Rules (see CLAUDE.md, "Git and file rules"):
- git add, commit and push, and PR creation, only through .claude/tools/ship.sh.
- File deletion needs the user's explicit yes: the hook asks for it.

Claude Code sends the tool call as JSON on stdin. The command is in
tool_input.command. The hook answers with a JSON permission decision on stdout.
Docs: https://code.claude.com/docs/en/hooks
"""
import json
import re
import sys

SHIP = r"^\s*(\./)?(\"?\$\{?CLAUDE_PROJECT_DIR\}?\"?/)?\.claude/tools/ship\.sh(\s|$)"

# git, then any global options (-C <dir>, -c <k=v>, --flag), then the subcommand.
GIT_OPTS = r"\bgit\b(?:\s+(?:-C\s+\S+|-c\s+\S+|--?[\w-]+(?:=\S+)?))*\s+"
BLOCKED = [
    (GIT_OPTS + r"(add|commit|push)\b", "git add, commit and push"),
    (r"\bgh\s+pr\s+(create|merge|edit|close|ready)\b", "gh pr changes"),
    (r"\bgh\s+api\b[^\n]*\bpulls\b[^\n]*(-X\s*(POST|PATCH|PUT)|\s-[fF]\s|--field|--raw-field)",
     "PR changes through gh api"),
]
DELETES = [
    (r"(^|[\s;&|(`])rm\s", "rm"),
    (GIT_OPTS + r"(rm|clean)\b", "git rm / git clean"),
    (r"\bunlink\s", "unlink"),
    (r"\bfind\b[^\n]*\s-delete\b", "find -delete"),
    (r"\bshred\s", "shred"),
]


def strip_quotes(cmd):
    """Remove quoted text, so a commit message can't hide shell operators."""
    return re.sub(r"'[^']*'|\"(?:\\.|[^\"\\])*\"", "''", cmd)


def decide(decision, reason):
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": decision,
            "permissionDecisionReason": reason,
        }
    }))
    sys.exit(0)


def main():
    data = json.load(sys.stdin)
    cmd = data.get("tool_input", {}).get("command", "")

    # ship.sh alone is allowed. Chaining it with other commands is not.
    if re.search(SHIP, cmd):
        if re.search(r"[;&|`]|\$\(", strip_quotes(cmd)):
            decide("deny", "Run .claude/tools/ship.sh on its own, not chained with other commands.")
        sys.exit(0)

    for pattern, label in BLOCKED:
        if re.search(pattern, cmd):
            decide("deny", f"Blocked: {label}. Use .claude/tools/ship.sh (the /ship skill) instead.")

    for pattern, label in DELETES:
        if re.search(pattern, cmd):
            decide("ask", f"This command deletes files ({label}). It needs the user's explicit yes.")

    sys.exit(0)


if __name__ == "__main__":
    main()
