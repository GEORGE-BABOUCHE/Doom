#!/bin/bash
# Blocks a stop once if CURRENT-TASK.md is stale, so Claude updates the log files.
input=$(cat)
echo "$input" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0
[ -n "$(find obs/Doom/CURRENT-TASK.md -mmin -10 2>/dev/null)" ] && exit 0
echo '{"decision":"block","reason":"Before stopping: overwrite obs/Doom/CURRENT-TASK.md and add a bullet to obs/Doom/Log/<today>.md."}'
