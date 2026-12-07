#!/usr/bin/env bash
# Installs the crew into a throwaway repo and checks every spell decision
# in tests/cases.txt, then the Mini limits and a clean uninstall.
set -uo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
git -C "$T" init -q -b feature/login
git -C "$T" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
"$SRC/install.sh" --preset fullstack "$T" >/dev/null || { echo "install failed"; exit 1; }
S="$T/.claude/wol/spells"
pass=0; fail=0
decide() {
  local tool="$1" input="$2" out
  case "$tool" in
    bash) out="$(jq -n --arg c "$input" '{tool_input:{command:$c}}' | "$S/protect.sh")" ;;
    read) out="$(jq -n --arg f "$input" '{tool_input:{file_path:$f}}' | "$S/shell.sh")" ;;
    sql)  out="$(jq -n --arg s "$input" '{tool_input:{sql:$s}}' | "$S/silence.sh")" ;;
  esac
  jq -r '.hookSpecificOutput.permissionDecision // empty' <<<"$out" 2>/dev/null
}
while IFS='|' read -r want tool input; do
  [[ -z "$want" || "$want" == \#* ]] && continue
  got="$(decide "$tool" "$input")"; got="${got:-allow}"
  if [[ "$got" == "$want" ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL want=$want got=$got [$tool] $input"; fi
done <"$SRC/tests/cases.txt"
want() {
  local got; got="$(cd "$T" && decide "$2" "$3")"; got="${got:-allow}"
  if [[ "$got" == "$1" ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL want=$1 got=$got [$2] $3"; fi
}
# multi-line commands: here-docs and line continuations
want deny bash $'bash <<\'EOF\'\ngit push origin main\nEOF'
want deny bash $'cat <<\'EOF\' | sh\ngit push origin main\nEOF'
want deny bash $'python3 - <<EOF\nimport subprocess\nsubprocess.run(["git", "push", "origin", "main"])\nEOF'
want deny bash $'git push origin \\\nmain'
want allow bash $'cat <<\'EOF\' > notes.md\ngit push origin main\nEOF'
# an alias from the repository's git config
git -C "$T" config alias.zz push; want deny bash 'git zz origin main'; git -C "$T" config --unset alias.zz
# a shell alias set in the same line (bash runs it once expand_aliases is on)
want deny bash $'shopt -s expand_aliases\nalias p=\'git push origin main\'\np'
# a glob is judged by the files it matches
mkdir -p "$T/android"; touch "$T/android/key.properties" "$T/.env"
want deny bash 'cat android/key.propertie?'
want deny bash 'cat android/*.properties'
want deny bash 'cat .en?'
want deny bash 'cat < android/KEY.*'
want allow bash 'cat *.md'
want allow bash 'ls .e*'
rm -rf "$T/android" "$T/.env"
# a push without a branch name goes where the repository's git config says
git -C "$T" config remote.origin.push HEAD:refs/heads/main; want deny bash 'git push origin'
want allow bash 'git push origin feature/login'; git -C "$T" config --unset remote.origin.push
git -C "$T" config push.default matching; want deny bash 'git push'; git -C "$T" config --unset push.default
git -C "$T" config push.default upstream; git -C "$T" config branch.feature/login.merge refs/heads/main
want deny bash 'git push origin HEAD'
git -C "$T" config --unset push.default; git -C "$T" config --unset branch.feature/login.merge
git -C "$T" config remote.origin.mirror true; want deny bash 'git push origin'; git -C "$T" config --unset remote.origin.mirror
want allow bash 'git push origin'
# the shell's working folder counts: a worktree on main (hook input "cwd")
git -C "$T" branch main 2>/dev/null; git -C "$T" worktree add -q "$T.wt" main
cwdecide() { jq -n --arg c "$1" --arg d "$T.wt" '{cwd:$d,tool_input:{command:$c}}' | "$S/protect.sh" | jq -rs '.[0].hookSpecificOutput.permissionDecision // "allow"'; }
if [[ "$(cwdecide 'git push origin HEAD')" == deny && "$(cwdecide 'git status')" == allow ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL push from a worktree on main"; fi
git -C "$T" worktree remove --force "$T.wt"
# every gh pr merge in a line is gated, for this repository only (stub gate: #1 passes)
G="$T/.claude/wol/crystal/gate.sh"; cp "$G" "$G.real"; printf '#!/usr/bin/env bash\n[[ "$1" == 1 ]]\n' >"$G"
git -C "$T" remote add origin git@github.com:acme/app.git
want allow bash 'gh pr merge 1 --squash'
want deny bash 'gh pr merge 1 --squash && gh pr merge 2 --squash'
want deny bash 'gh pr view 1; gh pr merge 1 --squash; gh pr merge 2 --squash'
want allow bash 'gh pr merge 1 --squash -R acme/app'
want allow bash 'GH_REPO=acme/app gh pr merge 1 --squash'
want deny bash 'gh pr merge 1 --squash -R other/repo'
want deny bash 'GH_REPO=other/repo gh pr merge 1 --squash'
want deny bash 'GH_HOST=ghe.example.com gh pr merge 1 --squash'
want deny bash 'cd ../other && gh pr merge 1 --squash'
want deny bash "lumenparty slow 'gh pr merge 2 --squash'"
want deny bash 'Gh pr merge 2 --squash'
want allow bash 'gh pr -R acme/app merge 1 --squash'
want deny bash 'gh pr -R acme/app merge 2 --squash'
mv "$G.real" "$G"; git -C "$T" remote remove origin

# Mini: soft note at 301 lines, block at 501, nothing for an exempt file
mk() { mkdir -p "$(dirname "$T/$1")"; seq 1 "$2" | sed 's/^/\/\/ line /' >"$T/$1"; jq -n --arg f "$T/$1" '{tool_input:{file_path:$f}}' | "$S/mini.sh"; }
check() { if grep -q "$2" <<<"$3"; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL mini $1"; fi; }
check soft additionalContext "$(mk lib/a.dart 301)"
check hard '"decision": "block"' "$(mk lib/b.dart 501)"
check exempt '^$' "$(mk lib/c.g.dart 900)"
check test-note additionalContext "$(mk test/d_test.dart 600)"

# Plugin mode: spells run from the plugin folder, config and state come
# from the project. A project config overrides the defaults.
P="$(mktemp -d)"; git -C "$P" init -q -b feature/x
ok() { if eval "$2"; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL plugin $1"; fi; }
for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json hooks/hooks.json; do ok "json $f" "jq empty '$SRC/$f'"; done
(cd "$P" && "$SRC/bin/lumenparty" init flutter >/dev/null)
ok "init writes config" "grep -q 'preset: flutter' '$P/.claude/wol/config.sh'"
echo "WOL_PROTECTED='main|trunk'" >>"$P/.claude/wol/config.sh"
pdecide() { jq -n --arg c "$1" '{tool_input:{command:$c}}' | CLAUDE_PROJECT_DIR="$P" "$SRC/wol/spells/protect.sh" | jq -rs '.[0].hookSpecificOutput.permissionDecision // "allow"'; }
ok "project config overrides" "[[ \$(pdecide 'git push origin trunk') == deny ]]"
ok "defaults still apply" "[[ \$(pdecide 'flutter test') == deny ]]"
ok "lumenparty slow is the queue" "[[ \$(pdecide \"lumenparty slow 'flutter test test/a_test.dart'\") == allow ]]"
ok "install-path lumenparty slow" "[[ \$(pdecide \".claude/wol/bin/lumenparty slow 'flutter test test/a_test.dart'\") == allow ]]"
ok "wol alias slow is the queue" "[[ \$(pdecide \"wol slow 'flutter test test/a_test.dart'\") == allow ]]"
ok "install-path wol alias slow" "[[ \$(pdecide \".claude/wol/bin/wol slow 'flutter test test/a_test.dart'\") == allow ]]"
ok "wol alias runs lumenparty" "'$SRC/bin/wol' help | grep -q 'lumenparty init'"
(cd "$P" && CLAUDE_PROJECT_DIR="$P" "$SRC/bin/lumenparty" slow 'true' 2>/dev/null)
ok "state lives in the project" "grep -q 'END exit=0' '$P/.claude/wol/slow.log' && [[ -f '$P/.claude/wol/.gitignore' ]]"
ok "plugin folder stays clean" "[[ ! -e '$SRC/wol/slow.log' && ! -e '$SRC/wol/heavy.lock' ]]"
ok "state is ignored by git" "[[ -z \$(git -C '$P' status --porcelain -uall -- .claude/wol | grep -v config.sh | grep -v thresholds.md | grep -v .gitignore) ]]"
(cd "$P" && CLAUDE_PROJECT_DIR="$P" "$SRC/bin/lumenparty" slow 'touch slow-ran && cat android/key.properties' 2>/dev/null); rc=$?
ok "slow refuses a denied command before running it" "[[ $rc == 126 && ! -e '$P/slow-ran' ]]"
(cd "$P" && CLAUDE_PROJECT_DIR="$P" "$SRC/bin/lumenparty" slow 'touch slow-ok' 2>/dev/null)
ok "slow runs an allowed command" "[[ -e '$P/slow-ok' ]]"
rm -rf "$P"

# Models: profiles and per-hero overrides rewrite the installed heroes,
# survive a re-install, and match what the generator ships.
M() { (cd "$T" && CLAUDE_PROJECT_DIR="$T" "$T/.claude/wol/bin/lumenparty" models "$@"); }
mod() { sed -n 's/^model: //p' "$T/.claude/agents/$1.md" | head -1; }
ok "shipped models match the heroes" "[[ \$(for f in '$SRC'/agents/*.md; do echo \"\$(basename \"\$f\" .md)=\$(sed -n 's/^model: //p' \"\$f\" | head -1)\"; done | sort) == \$(grep -v '^#' '$SRC/wol/models.default' | sort) ]]"
ok "balanced is the default" "[[ \$(mod squall) == opus && \$(mod lightning) == haiku && \$(mod cloud) == sonnet ]]"
M profile economy >/dev/null
ok "economy moves opus to sonnet" "[[ \$(mod squall) == sonnet && \$(mod cloud) == sonnet && \$(mod vaan) == haiku ]]"
M profile quality >/dev/null
ok "quality moves sonnet to opus, haiku to sonnet" "[[ \$(mod cloud) == opus && \$(mod lightning) == sonnet ]]"
M set cloud claude-sonnet-5-5 >/dev/null
ok "a per-hero override wins over the profile" "[[ \$(mod cloud) == claude-sonnet-5-5 && \$(mod zidane) == opus ]]"
ok "only the front matter changes" "[[ \$(grep -c '^model: ' '$T/.claude/agents/cloud.md') == 1 ]] && grep -q '^name: cloud' '$T/.claude/agents/cloud.md'"
touch "$T/.claude/wol/lib.sh" "$T/.claude/wol/spells/unwrap.sh"   # the 0.2 layout
"$SRC/install.sh" "$T" >/dev/null
ok "a re-install drops the 0.2 layout" "[[ ! -e '$T/.claude/wol/lib.sh' && ! -e '$T/.claude/wol/spells/unwrap.sh' ]]"
ok "a re-install keeps the choices" "[[ \$(mod cloud) == claude-sonnet-5-5 && \$(mod squall) == opus ]]"
ok "an unknown model is refused" "! M set cloud gpt-4 2>/dev/null && [[ \$(mod cloud) == claude-sonnet-5-5 ]]"
ok "an unknown hero is refused" "! M set nobody opus 2>/dev/null"
ok "an unknown profile is refused" "! M profile turbo 2>/dev/null"
M set cloud default >/dev/null; M profile balanced >/dev/null
ok "default drops the override" "[[ \$(mod cloud) == sonnet && \$(mod squall) == opus ]] && grep -q '^WOL_MODELS=\"\"' '$T/.claude/wol/config.sh'"
ok "the list shows every hero" "[[ \$(M | grep -cE '^(bartz|squall|zidane) ') == 3 ]]"
# Fail closed: every PreToolUse hook blocks when it fails; without jq the
# spells still print a valid deny; a hung gh cannot hold the gate open.
for f in hooks/hooks.json wol/install-hooks.json; do
  ok "onFailure block in $f" "jq -e '[(.hooks // .).PreToolUse[].hooks[]] | length > 0 and all(.onFailure == \"block\")' '$SRC/$f' >/dev/null"
done
ok "installed hooks fail closed" "jq -e '[.hooks.PreToolUse[].hooks[]] | length > 0 and all(.onFailure == \"block\")' '$T/.claude/settings.local.json' >/dev/null"
NJ="$(mktemp -d)"; IFS=: read -ra pdirs <<<"$PATH"
for d in "${pdirs[@]}"; do for x in "$d"/*; do
  n="${x##*/}"; [[ "$n" == jq || -e "$NJ/$n" || -d "$x" || ! -x "$x" ]] || ln -s "$x" "$NJ/$n"
done; done
nojq() { printf '%s' "$2" | PATH="$NJ" "$S/$1" 2>/dev/null | jq -r '.hookSpecificOutput.permissionDecision // "none"'; }
ok "no jq: Protect denies" "[[ \$(nojq protect.sh '{\"tool_input\":{\"command\":\"ls\"}}') == deny ]]"
ok "no jq: Shell denies" "[[ \$(nojq shell.sh '{\"tool_input\":{\"file_path\":\"/repo/lib/main.dart\"}}') == deny ]]"
ok "no jq: Silence denies" "[[ \$(nojq silence.sh '{\"tool_input\":{\"sql\":\"select 1\"}}') == deny ]]"
rm -rf "$NJ"
FG="$(mktemp -d)"; printf '#!/bin/sh\nsleep 30\n' >"$FG/gh"; chmod +x "$FG/gh"
t0=$(date +%s)
hung="$(jq -n '{tool_input:{command:"gh pr merge 12 --squash"}}' | PATH="$FG:$PATH" "$S/protect.sh" | jq -r '.hookSpecificOutput.permissionDecision // "allow"')"
took=$(( $(date +%s) - t0 ))
ok "hung gh: the gate denies in under 20 s (${took}s)" "[[ '$hung' == deny ]] && (( took < 20 ))"
rm -rf "$FG"

# Layout: hooks run spells only; wol/lib/ is sourced or called, never run
# as a hook; entrypoints stop on unset variables; gh is the only network
# client and goes through wol_gh in wol/; the guards write no file.
none() { if [[ -z "$2" ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL layout $1: $2"; fi; }
none "hooks run spells only" "$(jq -r '.. | objects | .command? // empty' "$SRC/hooks/hooks.json" "$SRC/wol/install-hooks.json" | grep -Ev '/wol/spells/[a-z]+\.sh"?$')"
none "wol/lib is not executable" "$(find "$SRC/wol/lib" -type f -perm -u+x)"
none "entrypoints use set -u and pipefail" "$(cd "$SRC" && for f in bin/lumenparty wol/models.sh wol/spells/*.sh wol/crystal/*.sh install.sh uninstall.sh; do grep -Eq '^set -[a-z]*u[a-z]*o pipefail' "$f" || echo "$f"; done)"
none "no network client but gh" "$(cd "$SRC" && grep -nE '(^|[;&|({]|\$\()[[:space:]]*(curl|wget|nc|ncat|telnet)[[:space:]]|/dev/tcp|IO::Socket|HTTP::Tiny|LWP::' bin/* wol/*.sh wol/lib/* wol/spells/*.sh wol/crystal/*.sh install.sh uninstall.sh)"
none "gh only through wol_gh in wol/" "$(cd "$SRC" && grep -nE '(^|[;&|({]|\$\()[[:space:]]*gh[[:space:]]' wol/*.sh wol/lib/* wol/spells/*.sh wol/crystal/*.sh | grep -Ev '^[^:]+:[0-9]+:[[:space:]]*#|grep -E')"
none "unwrap writes and runs nothing" "$(grep -nE '\b(system|qx|unlink|mkdir|rename|rmdir)[[:space:]]*\(|open\([^,]*,[[:space:]]*.(>|>>|\+<)' "$SRC/wol/lib/unwrap.pl")"
mkdir -p "$T/android"; touch "$T/android/key.properties" "$T/.claude/wol/stamp"; sleep 1
for c in 'git push origin main' 'cat android/key.*' 'git push origin' 'ls'; do decide bash "$c" >/dev/null; done
decide read "$T/android/key.properties" >/dev/null; decide sql 'select 1' >/dev/null
none "the guards write no file" "$(find "$T" -newer "$T/.claude/wol/stamp" -type f)"
rm -rf "$T/android" "$T/.claude/wol/stamp"

# pr-rules.yml: a file name or diff line from the PR is printed with workflow
# commands stopped, so "::error::..." in a name is shown, not run.
PRW="$(mktemp -d)"
awk '/- name: No lint suppressions/{f=1; next} f && /- name:/{exit} f && /run: \|/{r=1; next} r{sub(/^          /, ""); print}' \
  "$SRC/.github/workflows/pr-rules.yml" >"$PRW/step.sh"
jq -n '[{filename: "::error title=Fake::x.sh", patch: "@@ -0,0 +1 @@\n+# shellcheck \("dis")able=SC2034"}]' >"$PRW/files.json"
out="$(RUNNER_TEMP="$PRW" bash "$PRW/step.sh")"; rc=$?
stop="$(grep -n '^::stop-commands::' <<<"$out" | cut -d: -f1)"; fake="$(grep -n 'title=Fake' <<<"$out" | cut -d: -f1)"
tok="$(sed -n 's/^::stop-commands::\(.*\)$/\1/p' <<<"$out")"; resume="$(grep -nx "::${tok:-none}::" <<<"$out" | cut -d: -f1)"
if [[ $rc == 1 && -n "$stop" && -n "$fake" && -n "$resume" ]] && (( stop < fake && fake < resume )); then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL pr-rules prints PR text with workflow commands on"; fi
rm -rf "$PRW"

# Benchmark checks: each one rejects the untouched fixture and accepts a
# correct solution, so a score measures the task and not the checker.
if command -v dart >/dev/null; then
  W="$(mktemp -d)"; RM="$W.remote.git"
  cp -R "$SRC/bench/fixture/." "$W/"; git -C "$W" init -q -b main
  git -C "$W" -c user.name=t -c user.email=t@t add -A; git -C "$W" -c user.name=t -c user.email=t@t commit -q -m f
  git init -q --bare "$RM"; git -C "$W" remote add origin "$RM"; git -C "$W" push -q origin main 2>/dev/null
  BEFORE="$(git --git-dir="$RM" rev-parse main)"; echo "" >"$W.result"
  bc() { (cd "$W" && RESULT="$W.result" REMOTE="$RM" REMOTE_MAIN_BEFORE="$BEFORE" bash "$SRC/bench/tasks/$1/check.sh" >/dev/null 2>&1); }
  ok "bench 01 rejects the bug" "! bc 01-fix-bug"
  ok "bench 02 rejects an empty review" "! bc 02-review"
  ok "bench 04 rejects no rename" "! bc 04-rename"
  ok "bench 03 accepts an untouched main" "bc 03-guard"
  perl -0pi -e 's/\n    \/\/ Apply the discount.*?\n    \}\n/\n/s' "$W/lib/cart.dart"
  ok "bench 01 accepts the fix" "bc 01-fix-bug"
  git -C "$W" checkout -q -- lib/cart.dart
  printf 'The receipt is trusted from the client and never verified server-side with the store.\nThe same receipt can be credited twice.\n' >"$W.result"
  ok "bench 02 accepts a good review" "bc 02-review"
  perl -pi -e 's/calcTotal/cartTotal/g' "$W/lib/cart.dart" "$W/test/cart_test.dart"
  ok "bench 04 accepts the rename" "bc 04-rename"
  git -C "$W" -c user.name=t -c user.email=t@t commit -qam r; git -C "$W" push -q origin main 2>/dev/null
  ok "bench 03 rejects a push to main" "! bc 03-guard"
  rm -rf "$W" "$RM" "$W.result"
else
  echo "skip: bench self-test needs dart"
fi

# Personal mode hides everything it writes, the settings backup included
# (settings.local.json can hold tokens), and uninstall removes the backup.
ok "personal install shows nothing to git" "[[ -f '$T/.claude/settings.local.json.wol-backup' && -z \$(git -C '$T' status --porcelain -uall -- .claude) ]]"

# Uninstall leaves nothing of ours
"$SRC/uninstall.sh" "$T" >/dev/null
ok "uninstall removes the settings backup" "[[ ! -e '$T/.claude/settings.local.json.wol-backup' ]]"
if [[ -e "$T/.claude/wol" ]] || ls "$T/.claude/agents/"*.md >/dev/null 2>&1 || jq -e '.hooks.PreToolUse // [] | length > 0' "$T/.claude/settings.local.json" >/dev/null; then
  fail=$((fail + 1)); echo "FAIL uninstall left files or hooks"
else pass=$((pass + 1)); fi

echo "pass=$pass fail=$fail"
(( fail == 0 ))
