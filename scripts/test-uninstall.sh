#!/usr/bin/env bash
# Test the leftover check of uninstall.sh. Only that loop runs, against a fake
# pluginkit, so nothing on this Mac is removed or unregistered.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { echo "FAIL: $1" >&2; exit 1; }

loop="$(sed -n '/^for id in /,/^done$/p' scripts/uninstall.sh)"
[ -n "$loop" ] || fail "leftover loop not found in scripts/uninstall.sh"

built="$(awk '/PRODUCT_BUNDLE_IDENTIFIER:.*\.(QuickLook|Thumbnail)$/ {print $2}' project.yml)"
[ "$(grep -c . <<<"$built")" -eq 2 ] || fail "expected two extension ids in project.yml, got: $built"

old="io.github.iwan-uschka.GPXPreview.QuickLook io.github.iwan-uschka.GPXPreview.Thumbnail"

# breaks-if: the loop drops a built or a 0.1.0 id, or project.yml renames an extension alone.
for want in $built $old; do # not `id`: the evaluated loop assigns that
  out="$(
    pluginkit() { if [ "${!#}" = "$want" ]; then echo "registered"; else echo "(no matches)"; fi; }
    eval "$loop"
  )"
  grep -qF "$want still listed" <<<"$out" || fail "leftover $want not reported"
  [ "$(grep -c 'still listed' <<<"$out")" -eq 1 ] || fail "more than $want reported: $out"
done

# breaks-if: the loop warns although pluginkit lists nothing.
for reply in "(no matches)" ""; do
  out="$(
    pluginkit() { echo "$reply"; }
    eval "$loop"
  )"
  [ -z "$out" ] || fail "warned on pluginkit reply '$reply': $out"
done

# breaks-if: a failing pluginkit aborts the uninstall or produces a warning.
out="$(
  pluginkit() { return 1; }
  eval "$loop"
)" || fail "loop aborted when pluginkit failed"
[ -z "$out" ] || fail "warned although pluginkit failed: $out"

echo "ok: uninstall leftover check"
