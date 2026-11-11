#!/usr/bin/env bash
# Usage: monitor-heap <program>
# Renders <program>.hp to <program>.ps and refreshes gv every 10 seconds while
# the profile grows.
render() {
  # hp2ps rejects a sample that is still being written, so cut after the last
  # complete one.
  local last
  last=$(grep -n END_SAMPLE "$1.hp" | tail -1 | cut -d : -f 1) || {
    echo "monitor-heap: no complete sample in $1.hp" >&2
    exit 1
  }
  head -n "$last" "$1.hp" | hp2ps >"$1.ps"
}

render "$1"
gv "$1.ps" &
gv_pid=$!
while true; do
  sleep 10
  render "$1"
  kill -HUP "$gv_pid"
done
