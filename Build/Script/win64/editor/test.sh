#!/usr/bin/env bash
# HorizonFrameworkDemo - Win64 editor gauntlet test runner
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../../.." && pwd)"
source "${SCRIPT_DIR}/../../../../Build/Base/Script/common.sh"

HOST_PLATFORM="${HOST_PLATFORM:-Win64}"
TARGET_PLATFORM="${TARGET_PLATFORM:-Win64}"
TARGET_CONFIGURATION="${TARGET_CONFIGURATION:-Development}"
KANOBUILD_GAUNTLET_BUILD_KIND="${KANOBUILD_GAUNTLET_BUILD_KIND:-Editor}"
KANOBUILD_GAUNTLET_TEST_BUILD_PATH="${KANOBUILD_GAUNTLET_TEST_BUILD_PATH:--build=editor}"
KANOBUILD_GAUNTLET_ENABLE_COVERAGE="${KANOBUILD_GAUNTLET_ENABLE_COVERAGE:-true}"
KANOBUILD_GAUNTLET_TEST_SUITE="${KANOBUILD_GAUNTLET_TEST_SUITE:-full}"
KANOBUILD_GAUNTLET_TEST_NODE_NAME="${KANOBUILD_GAUNTLET_TEST_NODE_NAME:-HorizonFrameworkDemoTest}"
KANOBUILD_ALLOW_EXTERNAL_GAUNTLET_TEST_NODE="${KANOBUILD_ALLOW_EXTERNAL_GAUNTLET_TEST_NODE:-1}"

if [[ -n "${KANOBUILD_EDITOR_REPORT_RESULT_DIR:-}" ]]; then
    # The shared Jenkins Editor pass supplies its freshly generated report.
    REPORT_INDEX_PATH="${KANOBUILD_EDITOR_REPORT_RESULT_DIR}/index.json"
else
    if [[ -z "${KANOBUILD_TEST_RESULT_REPORT_DIRECTORY:-}" ]]; then
        AUTOMATION_REPORT_ROOT="${REPO_ROOT}/Intermediate/Automation"
        mkdir -p "${AUTOMATION_REPORT_ROOT}"
        KANOBUILD_TEST_RESULT_REPORT_DIRECTORY="$(mktemp -d "${AUTOMATION_REPORT_ROOT}/editor-test.XXXXXXXX")"
    fi
    KANOBUILD_TEST_RESULT_REPORT_DIRECTORY="$(build_native_path "${KANOBUILD_TEST_RESULT_REPORT_DIRECTORY}")"

    export HOST_PLATFORM TARGET_PLATFORM TARGET_CONFIGURATION
    export KANOBUILD_GAUNTLET_BUILD_KIND KANOBUILD_GAUNTLET_TEST_BUILD_PATH KANOBUILD_GAUNTLET_ENABLE_COVERAGE
    export KANOBUILD_GAUNTLET_TEST_SUITE KANOBUILD_ALLOW_EXTERNAL_GAUNTLET_TEST_NODE
    export KANOBUILD_GAUNTLET_TEST_NODE_NAME KANOBUILD_TEST_RESULT_REPORT_DIRECTORY

    build_run_gauntlet_test "$@"
    if [[ "${KANOBUILD_DRY_RUN:-}" == "1" ]]; then
        exit 0
    fi
    REPORT_INDEX_PATH="${KANOBUILD_TEST_RESULT_REPORT_DIRECTORY}/index.json"
fi

if command -v pwsh >/dev/null 2>&1; then
    POWERSHELL_BIN="$(command -v pwsh)"
elif command -v powershell.exe >/dev/null 2>&1; then
    POWERSHELL_BIN="$(command -v powershell.exe)"
else
    echo "Automation report verification requires pwsh or powershell.exe on PATH." >&2
    exit 1
fi

VERIFIER_PATH="${REPO_ROOT}/Build/Script/reports/verify/verify_nonzero_automation_report.ps1"
POWERSHELL_ARGS=(
    -NoLogo
    -NoProfile
    -NonInteractive
    -ExecutionPolicy Bypass
    -File "$(build_native_path "${VERIFIER_PATH}")"
    -ReportPath "$(build_native_path "${REPORT_INDEX_PATH}")"
)
if [[ "${KANOBUILD_GAUNTLET_TEST_SUITE}" == "full" ]]; then
    REQUIRED_CASES=(
        Plugin.HorizonFramework.Editor.StringTableFactory.ImportAndReimport
        Plugin.HorizonFramework.Materials.EditorInstanceReregistration
        Plugin.HorizonFramework.Tutorial.FirstRun.SaveContract
    )
    # Guard the qualified inventory floor while allowing new product cases.
    POWERSHELL_ARGS+=(-MinimumExecutedCount 43 -RequiredCaseList "$(IFS=,; echo "${REQUIRED_CASES[*]}")")
fi
"${POWERSHELL_BIN}" "${POWERSHELL_ARGS[@]}"
