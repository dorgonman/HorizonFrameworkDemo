#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../../.." && pwd)"

LOAD_CONFIG_SH="${REPO_ROOT}/Build/Base/Script/reports/common/load-config.sh"
PRODUCT_TEST_SH="${REPO_ROOT}/Build/Script/win64/editor/test.sh"
PRODUCT_CS_NODE="${REPO_ROOT}/Build/Script/HorizonFrameworkDemo.Automation/HorizonFrameworkDemoTest.cs"

EXPECTED_NODE="HorizonFrameworkDemoTest"
NARROW_COMMAND="Automation RunTests Plugin.HorizonFramework;Quit"
BROAD_COMMAND="StartsWith:Plugin+StartsWith:_Game+StartsWith:Project.Functional Tests"
EDITOR_ROLE="Config.RequireRole(UnrealTargetRole.Editor);"
CLIENT_ROLE="UnrealTargetRole.Client"
SERVER_ROLE="UnrealTargetRole.Server"
CLIENT_COUNT_PARAM='ParseValue("numclients"'
SERVER_PARAM='ParseParam("server")'
MAX_DURATION="Config.MaxDuration = 5 * 600;"
NATIVE_REPORT_NORMALIZATION='KANOBUILD_TEST_RESULT_REPORT_DIRECTORY="$(build_native_path "${KANOBUILD_TEST_RESULT_REPORT_DIRECTORY}")"'

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

assert_file() { [[ -f "$1" ]] || fail "missing required product file: $1"; }
assert_eq() { [[ "$3" == "$2" ]] || fail "$1: expected '$2', got '$3'"; }
assert_contains() { [[ "$2" == *"$3"* ]] || fail "$1: missing required text '$3'"; }
assert_not_contains() { [[ "$2" != *"$3"* ]] || fail "$1: contains forbidden text '$3'"; }

assert_file "${LOAD_CONFIG_SH}"
assert_file "${PRODUCT_TEST_SH}"
assert_file "${PRODUCT_CS_NODE}"

# Pin loader roots so kct_load_effective_config observes only the merged
# repository config, with no state leaked from a parent shell.
KANO_CPP_TEST_SKILL_ROOT="${REPO_ROOT}/Build/Base/Script"
KANO_CPP_TEST_WORKSPACE_ROOT="${REPO_ROOT}"
export KANO_CPP_TEST_SKILL_ROOT KANO_CPP_TEST_WORKSPACE_ROOT

# Pre-clear every variable kct_load_effective_config may publish so the
# assertions below observe the loader's output, not inherited state.
unset KANO_CPP_TEST_CONFIG_COVERAGE_PROVIDER \
      KANO_COVERAGE_PROVIDER \
      KANO_CPP_TEST_CONFIG_COVERAGE_EXCLUDE_PATHS \
      KANO_OPENCPPCOVERAGE_EXCLUDED_SOURCES \
      KANO_CPP_TEST_CONFIG_REPORT_SLUG_TEMPLATE \
      KANO_CPP_TEST_CONFIG_TEST_DEFAULT_FILTER \
      KANOBUILD_GAUNTLET_TEST_NODE_NAME || true

# shellcheck disable=SC1090
source "${LOAD_CONFIG_SH}"

kct_load_effective_config

assert_eq "KANO_CPP_TEST_CONFIG_TEST_DEFAULT_FILTER" "${EXPECTED_NODE}" "${KANO_CPP_TEST_CONFIG_TEST_DEFAULT_FILTER:-}"
assert_eq "KANOBUILD_GAUNTLET_TEST_NODE_NAME" "${EXPECTED_NODE}" "${KANOBUILD_GAUNTLET_TEST_NODE_NAME:-}"

# build_resolve_gauntlet_test_node_name falls back to BootTest when the
# candidate scan misses the project-local C# node (a junctioned native
# Windows project path is invisible to Git Bash find); the wrapper must
# opt in explicitly so a product-declared node survives that fallback.
WRAPPER_BODY="$(cat "${PRODUCT_TEST_SH}")"
assert_contains "Build/Script/win64/editor/test.sh" "${WRAPPER_BODY}" "KANOBUILD_ALLOW_EXTERNAL_GAUNTLET_TEST_NODE"
assert_contains "Build/Script/win64/editor/test.sh" "${WRAPPER_BODY}" "${NATIVE_REPORT_NORMALIZATION}"

CS_BODY="$(cat "${PRODUCT_CS_NODE}")"
assert_contains "Build/Script/HorizonFrameworkDemo.Automation/HorizonFrameworkDemoTest.cs" "${CS_BODY}" "${NARROW_COMMAND}"
assert_not_contains "Build/Script/HorizonFrameworkDemo.Automation/HorizonFrameworkDemoTest.cs" "${CS_BODY}" "${BROAD_COMMAND}"
assert_contains "Build/Script/HorizonFrameworkDemo.Automation/HorizonFrameworkDemoTest.cs editor role" "${CS_BODY}" "${EDITOR_ROLE}"
assert_not_contains "Build/Script/HorizonFrameworkDemo.Automation/HorizonFrameworkDemoTest.cs client role" "${CS_BODY}" "${CLIENT_ROLE}"
assert_not_contains "Build/Script/HorizonFrameworkDemo.Automation/HorizonFrameworkDemoTest.cs server role" "${CS_BODY}" "${SERVER_ROLE}"
assert_not_contains "Build/Script/HorizonFrameworkDemo.Automation/HorizonFrameworkDemoTest.cs client count" "${CS_BODY}" "${CLIENT_COUNT_PARAM}"
assert_not_contains "Build/Script/HorizonFrameworkDemo.Automation/HorizonFrameworkDemoTest.cs server parameter" "${CS_BODY}" "${SERVER_PARAM}"
assert_contains "Build/Script/HorizonFrameworkDemo.Automation/HorizonFrameworkDemoTest.cs timeout" "${CS_BODY}" "${MAX_DURATION}"

printf '[test_horizonframework_automation_contract] PASS\n'
