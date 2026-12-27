#!/usr/bin/env bash
# contain.sh COMMAND...: run a compiler command in its own memory cgroup on a Linux CI runner.
# The compiler's peak is above the 16 GB of a GitHub-hosted runner. Without a limit it can push the runner's own agent
# into swap, and GitHub then ends the job with "lost communication with the server". Inside the limit only the compiler swaps.
set -euo pipefail
reserve_kb=$((5 * 512 * 1024)) # 2.5 GiB for the agent and the system

if [[ "$(uname -s)" = Linux && -f /sys/fs/cgroup/cgroup.controllers ]]; then
  total_kb=$(awk '/^MemTotal:/ { print $2 }' /proc/meminfo)
  group=/sys/fs/cgroup/compiler.$$
  if sudo mkdir "$group" && echo $(( (total_kb - reserve_kb) * 1024 )) | sudo tee "$group/memory.max" >/dev/null &&
    echo $$ | sudo tee "$group/cgroup.procs" >/dev/null; then
    echo "Compiler memory limit: $(( (total_kb - reserve_kb) / 1024 )) MiB, then swap"
  else
    echo '::warning::Could not limit the compiler memory; running without a limit'
  fi
fi
exec "$@"
