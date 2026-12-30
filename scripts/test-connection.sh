#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
TEST_DIR="$(mktemp -d)"
trap 'rm -rf "$TEST_DIR"' EXIT
swiftc Sources/UUDisplay/UUConnectionState.swift tests/connection-main.swift -o "$TEST_DIR/connection-tests"
"$TEST_DIR/connection-tests"
swiftc Sources/UUDisplay/UUWindowClosePolicy.swift tests/window-policy-main.swift -o "$TEST_DIR/window-policy-tests"
"$TEST_DIR/window-policy-tests"
swiftc Sources/UUDisplay/UUActivity.swift tests/activity-main.swift -o "$TEST_DIR/activity-tests"
"$TEST_DIR/activity-tests"
swiftc Sources/UUDisplay/UUConnectionState.swift Sources/UUDisplay/UUMonitor.swift tests/monitor-main.swift -o "$TEST_DIR/monitor-tests"
"$TEST_DIR/monitor-tests"
swiftc Sources/UUDisplay/LoginAgent.swift Sources/UUDisplay/Log.swift tests/login-agent-main.swift -o "$TEST_DIR/login-agent-tests"
"$TEST_DIR/login-agent-tests"
