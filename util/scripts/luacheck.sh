#!/usr/bin/env bash
# Run luacheck on the game's own code with the root .luacheckrc.
#
# usage: util/scripts/luacheck.sh [--baseline FILE] [OUT]
#   OUT              write the raw warnings here (default: ${TMPDIR:-/tmp}/luacheck.txt)
#   --baseline FILE  print only warnings that are not in a saved run (OUT of an earlier run).
#                    Compared on file + code + message, so line numbers may move.
#                    Exit 1 if any warning was added.
#
# Exit: 0 ok, 1 warnings added (with --baseline), 2 luacheck or usage error.
#
# luacheck only reads the config in (or above) the directory it runs in, so mods that ship
# their own .luacheckrc are run from their own directory. Keep this list in sync with the
# "Own .luacheckrc" entries in exclude_files of the root .luacheckrc.
set -u

own_config_mods=(
    mods/sbz_ui_mods/sbz_ui
    mods/sbz_ui_mods/support/flow
    mods/sbz_ui_mods/support/flow_extras
    mods/sbz_ui_mods/support/flow_inspector
    mods/sbz_ui_mods/support/formspec_ast
)

baseline=""
out=""
while [ $# -gt 0 ]; do
    case "$1" in
        --baseline)
            [ $# -ge 2 ] || { echo "error: --baseline needs a file" >&2; exit 2; }
            baseline="$2"
            shift 2
            ;;
        -h | --help)
            sed -n '2,/^set -u/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        -*)
            echo "error: unknown option $1" >&2
            exit 2
            ;;
        *)
            [ -z "$out" ] || { echo "error: more than one output path" >&2; exit 2; }
            out="$1"
            shift
            ;;
    esac
done
out="${out:-${TMPDIR:-/tmp}/luacheck.txt}"

command -v luacheck > /dev/null || { echo "error: luacheck not found in PATH" >&2; exit 2; }
if [ -n "$baseline" ] && [ ! -f "$baseline" ]; then
    echo "error: baseline file not found: $baseline" >&2
    exit 2
fi

# Resolve paths before changing directory.
[ -z "$baseline" ] || baseline="$(cd "$(dirname "$baseline")" && pwd)/$(basename "$baseline")"
case "$out" in /*) ;; *) out="$PWD/$out" ;; esac

cd "$(dirname "$0")/../.." || exit 2

lc() { luacheck --config .luacheckrc --formatter plain --codes --no-color "$@"; }

: > "$out"
fail=0

# Explicit --config: never fall back to a .luacheckrc above the game root.
lc . >> "$out"
[ $? -ge 2 ] && fail=1

for dir in "${own_config_mods[@]}"; do
    # Stubs for LuaLS only; never executed (same exclusion as the root config).
    (cd "$dir" && luacheck . --config .luacheckrc --formatter plain --codes --no-color \
        --exclude-files '**/lua_ls/**') |
        sed "s|^|$dir/|" >> "$out"
    [ "${PIPESTATUS[0]}" -ge 2 ] && fail=1
done

if [ "$fail" -ne 0 ]; then
    echo "error: luacheck failed (bad config or unreadable file), see $out" >&2
    exit 2
fi

echo "Warnings by code (raw output: $out)"
grep -oE '\(W[0-9]+\)' "$out" | sort | uniq -c | sort -rn | awk '{ printf "  %-6s %7d\n", $2, $1 }'
printf "  %-6s %7d\n" total "$(grep -cE '^[^ ]+:[0-9]+:[0-9]+: \(' "$out")"

[ -n "$baseline" ] || exit 0

# Key = file, code and message; line and column are dropped.
key='{ f = $0; sub(/:[0-9]+:[0-9]+: /, "\t", f); print f }'
awk "$key" "$baseline" | sort | uniq -c | awk '{ n = $1; sub(/^ *[0-9]+ /, ""); print n "\t" $0 }' > "$out.base.tmp"

added=$(awk -F'\t' '
    NR == FNR { allowed[$2 "\t" $3] = $1; next }
    {
        line = $0
        k = line
        sub(/:[0-9]+:[0-9]+: /, "\t", k)
        if (++seen[k] > allowed[k] + 0) { print line; n++ }
    }
    END { exit n > 0 ? 1 : 0 }
' "$out.base.tmp" "$out")
status=$?

removed=$(awk -F'\t' '
    NR == FNR { allowed[$2 "\t" $3] = $1; next }
    { k = $0; sub(/:[0-9]+:[0-9]+: /, "\t", k); seen[k]++ }
    END { for (k in allowed) if (allowed[k] > seen[k] + 0) n += allowed[k] - seen[k]; print n + 0 }
' "$out.base.tmp" "$out")
rm -f "$out.base.tmp"

echo
if [ "$status" -ne 0 ]; then
    echo "Warnings added since baseline:"
    echo "$added"
    echo "$(echo "$added" | wc -l | tr -d ' ') added, $removed no longer present"
    exit 1
fi
echo "No warnings added since baseline ($removed no longer present)."
