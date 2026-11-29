#!/usr/bin/env bash
# ship-kit guardrail (copied from ship-kit templates, kit version 0.1.0).
# Claude Code guardrail: block Claude from pushing straight to the protected
# branch. Everything Claude ships goes through a pull request (use /ship).
# Runs before every Bash command Claude makes in this repo; exit 2 = block.
# Works out where each `git push` would land: a bare HEAD, @ or no refspec
# means the current branch; --all and --mirror include the protected branch.

# The branch Claude may not push to. Set by the installer (the default branch).
PROTECTED_BRANCH="main"

input=$(cat)
branch=$(git -C "${CLAUDE_PROJECT_DIR:-.}" rev-parse --abbrev-ref HEAD 2>/dev/null)
BRANCH="$branch" PROTECTED="$PROTECTED_BRANCH" python3 -c '
import json, os, re, shlex, sys
cmd = json.loads(sys.argv[1] or "{}").get("tool_input", {}).get("command", "")
if "push" not in cmd:
    sys.exit(0)
cur = os.environ.get("BRANCH", "")
protected = os.environ.get("PROTECTED") or "main"
def norm(ref):
    ref = ref.lstrip("+")
    if ref in ("", "HEAD", "@"):
        return cur
    return re.sub(r"^refs/heads/", "", ref)
lex = shlex.shlex(cmd, posix=True, punctuation_chars=True)
lex.whitespace_split = True
try:
    toks = list(lex)
except ValueError:
    toks = cmd.split()
segs, seg = [], []
for tok in toks:
    if tok and set(tok) <= set("&|;()"):
        segs.append(seg); seg = []
    else:
        seg.append(tok)
segs.append(seg)
def gitsub(t, sub):
    return sub in t and any(x == "git" or x.endswith("/git") for x in t[:t.index(sub)])
for t in segs:
    # A checkout/switch earlier in the same command changes what "current branch" means.
    for sub in ("checkout", "switch"):
        if gitsub(t, sub):
            rest = t[t.index(sub) + 1:]
            rest = rest[:rest.index("--")] if "--" in rest else rest
            pos = [a for a in rest if not a.startswith("-")]
            if pos:
                cur = pos[0]
                # -t/--track origin/x creates and switches to local x
                if any(a in ("-t", "--track") or a.startswith("--track=") for a in rest) \
                        and not any(a in ("-b", "-B", "-c", "-C") for a in rest):
                    cur = cur.split("/", 1)[-1]
            elif "-" in rest:
                cur = protected  # "git checkout -" goes to an unknown branch: assume the worst
    if "push" not in t or not any(x == "git" or x.endswith("/git") for x in t[:t.index("push")]):
        continue
    args = t[t.index("push") + 1:]
    if any(a in ("--all", "--mirror") for a in args):
        sys.exit(2)
    pos = [a for a in args if not a.startswith("-")]
    specs = pos[1:]
    dests = [norm(s.split(":", 1)[1] if ":" in s else s) for s in specs] or [cur]
    if protected in dests:
        sys.exit(2)
sys.exit(0)
' "$input"
rc=$?
# Fail closed: if the check itself couldn't run (no python3, bad input), block anything that mentions push.
if [ $rc -ne 0 ] && [ $rc -ne 2 ]; then
  case "$input" in *push*) rc=2 ;; esac
fi
if [ $rc -eq 2 ]; then
  echo "Blocked: Claude doesn't push to $PROTECTED_BRANCH in this repo. Create a branch and use /ship to open a pull request." >&2
  exit 2
fi
exit 0
