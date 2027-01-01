#!/bin/bash
# SPDX-Identifier: gpl-2.0-or-later
set -eu
cd "$(dirname "$0")/.."

# Exercise /bin/sh as dash even on systems where sh is Bash.
interpreter() {
    case "$(head -n 1 "$1")" in
        '#!/bin/bash') echo bash ;;
        '#!/bin/sh') echo dash ;;
        *) echo "Unknown interpreter for $1" >&2; return 1 ;;
    esac
}

failed=0
for script in ci_submit dummy_lib.sh jenkins_lib.sh pw_mon recheck_tool series_db_lib.sh; do
    shell=$(interpreter "$script")
    "$shell" -n "$script" || failed=1
done

# Parsing alone misses the use of 'source' and '==' in recheck_tool.
shell=$(interpreter recheck_tool)
status=0
home=$(mktemp -d)
trap 'rmdir "$home"' EXIT
output=$(env -i PATH="$PATH" HOME="$home" "$shell" ./recheck_tool --update 2>&1) || status=$?
if [ "$status" -ne 1 ] || [ "$output" != "Need to set a series-id and a new recheck state when updating." ]; then
    echo "Unexpected recheck_tool result ($status): $output" >&2
    failed=1
fi
exit "$failed"
