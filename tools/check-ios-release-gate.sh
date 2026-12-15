#!/bin/sh
# The iOS release gate (decision 111, 15.12.2026; decision 112 widened it the same day). Used by ios-release.yml.
# usage: check-ios-release-gate.sh <release sha>        env: GITHUB_REPOSITORY, GH_TOKEN (read only: actions: read)
# Accepts the newest iOS run (ios.yml) that: ran in THIS repository (not a fork), event push or workflow_dispatch, head branch
# main or claude/*, concluded success, whose job "App build ..." succeeded with its steps "Build for the simulator" and
# "App tests ..." each success (checked by name; skipped or cancelled never count), and whose own head_sha differs from the
# release sha only by docs/, design/, research/ or Markdown (tools/check-ios-same-code.sh; it need not be an ancestor).
# Writes the release record (run id, event, branch, both shas, the empty diff) to stdout and $GITHUB_STEP_SUMMARY.
set -u
R="$1"
REPO="${GITHUB_REPOSITORY:?}"
OUT="${RUNNER_TEMP:-/tmp}"
gh api "repos/$REPO/actions/workflows/ios.yml/runs?status=success&per_page=100" > "$OUT/ios-runs.json" || { echo "::error::cannot list ios.yml runs"; exit 1; }
python3 - "$REPO" "$OUT/ios-runs.json" > "$OUT/ios-candidates.txt" <<'PY'
import json, sys
repo, f = sys.argv[1], sys.argv[2]
for r in json.load(open(f))["workflow_runs"]:
    hr = r.get("head_repository") or {}
    if r["conclusion"] != "success" or r["event"] not in ("push", "workflow_dispatch"): continue
    if hr.get("full_name") != repo or hr.get("fork"): continue
    b = r.get("head_branch") or ""
    if not (b == "main" or b.startswith("claude/")): continue
    print(r["id"], r["head_sha"], r["event"], b)
PY
while read -r id t ev br; do
  git cat-file -e "$t^{commit}" 2>/dev/null || git fetch -q origin "$t" 2>/dev/null || true
  if ! out=$(sh tools/check-ios-same-code.sh "$t" "$R" 2>&1); then continue; fi
  ok=$(gh api "repos/$REPO/actions/runs/$id/jobs?per_page=50" | python3 -c '
import json, sys
jobs = json.load(sys.stdin)["jobs"]
j = [x for x in jobs if x["name"].startswith("App build")]
if not j or j[0]["conclusion"] != "success": print("no"); sys.exit()
st = {s["name"]: s["conclusion"] for s in j[0]["steps"]}
need = [n for n in st if n.startswith("Build for the simulator") or n.startswith("App tests")]
has_b = any(n.startswith("Build for the simulator") for n in need)
has_t = any(n.startswith("App tests") for n in need)
print("yes" if has_b and has_t and all(st[n] == "success" for n in need) else "no")')
  if [ "$ok" != "yes" ]; then echo "run $id ($ev, $br) on $t: same code, but the App build job or its build/app-test steps did not all succeed, not counted"; continue; fi
  echo "$out"
  MSG="RELEASE RECORD: green iOS run $id (event $ev, branch $br) on $t, release commit $R, app build and app tests passed, the diff between the two commits is empty of app code (only docs, design, research, Markdown)"
  echo "accepted: $MSG"
  [ -n "${GITHUB_STEP_SUMMARY:-}" ] && echo "$MSG" >> "$GITHUB_STEP_SUMMARY"
  exit 0
done < "$OUT/ios-candidates.txt"
echo "::error::no green iOS run (push or manual, on main or claude/*, in this repo) with the App build and app tests passed on commit $R or on a commit whose app code is identical (only docs, design, research, Markdown differ): wait for or start one (docs/OPERATIONS.md, release list)"
exit 1
