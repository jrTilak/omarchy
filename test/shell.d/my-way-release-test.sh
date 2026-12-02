#!/bin/bash

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/base-test.sh"

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME="Release Test" GIT_AUTHOR_EMAIL="test@example.invalid"
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
export GIT_EDITOR=true
script="$ROOT/scripts/my-way-release"

git init -q -b upstream "$scratch/upstream"
cd "$scratch/upstream"
printf 'base\n' >defaults
git add defaults
git commit -qm 'Upstream base'
git tag v1
git clone -q "$scratch/upstream" "$scratch/work"

# The new tag exists only upstream, so replay must fetch it first.
printf 'new upstream feature\n' >feature
git add feature
git commit -qm 'Upstream feature'
git tag -a v2 -m 'Release two'
printf 'upstream changed the default\n' >defaults
git commit -qam 'Conflicting upstream default'
git tag v3

cd "$scratch/work"
git switch -qc custom v1
printf 'personal default\n' >defaults
git commit -qam 'Personal default'
printf 'personal app\n' >app
git add app
git commit -qm 'Personal app'
source_head=$(git rev-parse HEAD)
export OMARCHY_UPSTREAM_REPO="$scratch/upstream"

# A global updateRefs preference must never rewrite the source branch.
git config rebase.updateRefs true
"$script" v1 v2 ported >"$scratch/success.log" 2>&1 || fail "release replay succeeds" "$(cat "$scratch/success.log")"
[[ $(git branch --show-current) == "ported" ]] || fail "replay checks out the new branch"
[[ $(git rev-parse custom) == "$source_head" ]] || fail "replay changed the source branch"
git merge-base --is-ancestor v2 HEAD || fail "new branch starts from the new release"
[[ $(git rev-list --count v2..HEAD) == 2 ]] || fail "replay carries exactly the personal commits"
[[ $(cat defaults) == "personal default" && $(cat app) == "personal app" && -f feature ]] || fail "replay lost personal or upstream changes"
[[ -z $(git status --porcelain) ]] || fail "successful replay leaves a clean checkout"
pass "release replay fetches the tag and preserves the original branch even with updateRefs enabled"

git switch -q custom
printf 'uncommitted work\n' >untracked
if "$script" v1 v2 dirty >"$scratch/dirty.log" 2>&1; then
  fail "dirty checkout was accepted"
fi
[[ $(cat untracked) == "uncommitted work" && $(git rev-parse HEAD) == "$source_head" ]] || fail "dirty checkout refusal changed user work"
if git show-ref --verify --quiet refs/heads/dirty; then fail "dirty checkout refusal created a branch"; fi
rm untracked
pass "untracked work blocks replay without switching or changing files"

ported_head=$(git rev-parse ported)
if "$script" v1 v2 ported >"$scratch/existing.log" 2>&1; then fail "existing destination was accepted"; fi
[[ $(git rev-parse ported) == "$ported_head" && $(git branch --show-current) == "custom" ]] || fail "existing branch was overwritten"
pass "an existing destination branch is never overwritten"

if "$script" v2 v3 wrong-base >"$scratch/base.log" 2>&1; then fail "a base outside the source history was accepted"; fi
[[ $(git branch --show-current) == "custom" ]] || fail "invalid base switched branches"
pass "replay rejects a tag outside the source history"

# A real content conflict must keep the sequencer available for continue/abort,
# without moving the original branch or silently choosing either side.
if "$script" v1 v3 conflicting >"$scratch/conflict.log" 2>&1; then fail "a content conflict was silently resolved"; fi
[[ -n $(git diff --name-only --diff-filter=U) ]] || fail "the conflict was not preserved"
[[ $(git rev-parse custom) == "$source_head" ]] || fail "a conflict moved the original branch"
if "$script" v1 v2 during-rebase >"$scratch/operation.log" 2>&1; then fail "a second replay started during a rebase"; fi
git rebase --abort
[[ $(git branch --show-current) == "conflicting" && $(git rev-parse HEAD) == "$source_head" ]] || fail "abort did not restore the new branch's original state"
pass "conflicts remain reviewable and can be aborted without losing the source branch"
