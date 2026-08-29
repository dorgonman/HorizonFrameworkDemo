#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../../.." && pwd)"

EDITOR_SOURCE="${REPO_ROOT}/Plugins/HorizonFrameworkPlugin/Source/HorizonFrameworkEditor/Private/HorizonFrameworkEditor.cpp"
RUNTIME_BUILD="${REPO_ROOT}/Plugins/HorizonFrameworkPlugin/Source/HorizonFramework/HorizonFramework.Build.cs"
EDITOR_BUILD="${REPO_ROOT}/Plugins/HorizonFrameworkPlugin/Source/HorizonFrameworkEditor/HorizonFrameworkEditor.Build.cs"

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

assert_file() { [[ -f "$1" ]] || fail "missing required product file: $1"; }
assert_contains() { [[ "$2" == *"$3"* ]] || fail "$1: missing required text '$3'"; }

dependency_block() {
    local label="$1"
    local body="$2"
    local marker="$3"
    local remainder="${body#*"${marker}"}"

    [[ "${remainder}" != "${body}" ]] || fail "${label}: missing dependency block '${marker}'"
    printf '%s' "${remainder%%);*}"
}

assert_file "${EDITOR_SOURCE}"
assert_file "${RUNTIME_BUILD}"
assert_file "${EDITOR_BUILD}"

EDITOR_SOURCE_BODY="$(cat "${EDITOR_SOURCE}")"
RUNTIME_BUILD_BODY="$(cat "${RUNTIME_BUILD}")"
EDITOR_BUILD_BODY="$(cat "${EDITOR_BUILD}")"

assert_contains "HorizonFrameworkEditor.cpp delegate storage" "${EDITOR_SOURCE_BODY}" \
    "FDelegateHandle AssetRegistryFilesLoadedHandle;"
assert_contains "HorizonFrameworkEditor.cpp delegate registration" "${EDITOR_SOURCE_BODY}" \
    "AssetRegistryFilesLoadedHandle = assetRegistryModule.Get().OnFilesLoaded().AddRaw("
assert_contains "HorizonFrameworkEditor.cpp idempotent teardown" "${EDITOR_SOURCE_BODY}" \
    "if (AssetRegistryFilesLoadedHandle.IsValid())"
assert_contains "HorizonFrameworkEditor.cpp exact delegate removal" "${EDITOR_SOURCE_BODY}" \
    ".OnFilesLoaded().Remove(AssetRegistryFilesLoadedHandle);"
assert_contains "HorizonFrameworkEditor.cpp delegate reset" "${EDITOR_SOURCE_BODY}" \
    "AssetRegistryFilesLoadedHandle.Reset();"

RUNTIME_PUBLIC_DEPS="$(dependency_block \
    "HorizonFramework.Build.cs" \
    "${RUNTIME_BUILD_BODY}" \
    "PublicDependencyModuleNames.AddRange")"
assert_contains "HorizonFramework.Build.cs public dependencies" "${RUNTIME_PUBLIC_DEPS}" '"CoreUObject"'
assert_contains "HorizonFramework.Build.cs public dependencies" "${RUNTIME_PUBLIC_DEPS}" '"Engine"'
assert_contains "HorizonFramework.Build.cs public dependencies" "${RUNTIME_PUBLIC_DEPS}" '"UMG"'

assert_contains "HorizonFrameworkEditor.Build.cs private dependencies" "${EDITOR_BUILD_BODY}" '"AssetTools"'
assert_contains "HorizonFrameworkEditor.Build.cs private dependencies" "${EDITOR_BUILD_BODY}" '"Settings"'

printf '[test_horizonframework_module_contract] PASS\n'
