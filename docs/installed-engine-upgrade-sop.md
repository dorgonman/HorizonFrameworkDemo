# Installed Engine Upgrade SOP

HorizonFrameworkDemo targets the installed Unreal Engine 5.9.0 at
`H:/EpicGames/Installed/UE_5.9`. HFW-TSK-0004 owns this upgrade.

## Scope

- Work on `dev/5.9` in the demo, plugin, runtime, and editor repositories.
- Update the project association, plugin engine/version metadata, project/Sonar
  version, Android display version, and current documentation together.
- Keep the source-plugin descriptor's `Installed=false` value and Version counter.
- Keep the shared `Build/Base` pin unchanged unless a separate change requires it.
- Do not resave assets or publish packages as part of local validation.

The checkout directory may be named `HorizonFrameworkDemo2`. The project and
target name remain `HorizonFrameworkDemo`, derived from the `.uproject` basename.

## Generate and Build

Run from the demo repository root in PowerShell. Override the engine only in the
current process because an ambient `UNREAL_ENGINE_ROOT` may select another checkout.
Leave compiler overrides unset so Unreal selects a supported toolchain.

```powershell
$frameworkProjectRoot = (Get-Location).Path.Replace('\', '/')
$env:UNREAL_ENGINE_ROOT = 'H:/EpicGames/Installed/UE_5.9'
$env:KANOBUILD_PROJECT_ROOT = $frameworkProjectRoot
$env:PROJECT_NAME = 'HorizonFrameworkDemo'
$env:PROJECT_FILE = "$frameworkProjectRoot/HorizonFrameworkDemo.uproject"
$env:PROJECT_BRANCH = 'dev/5.9'
$env:KANOBUILD_SKIP_SUBST = '1'
Remove-Item Env:KANOBUILD_UBT_ARGS, Env:PROJECT_UBT_ARGS -ErrorAction SilentlyContinue

& "$env:UNREAL_ENGINE_ROOT/Engine/Build/BatchFiles/Build.bat" -projectfiles "-project=$env:PROJECT_FILE" -game -rocket -progress
Set-Location "$frameworkProjectRoot/Build/Base"
$env:BUILD_GRAPH_TARGET = 'CompileEditorOnly'
pixi run build-win64-editor-development
Remove-Item Env:BUILD_GRAPH_TARGET
```

Regenerate Visual Studio files after changing engines. Both `.sln` and `.slnx`
outputs are ignored. The Automation C# project imports generated `.csproj.props`,
prefers UBT's `EngineDir`, and falls back to the ambient root only when needed.
Installed engines use their prebuilt AutomationTool DLLs automatically.

## Full Automation Suite

Run UAT and Editor validation serially across Horizon projects. The shared wrapper
creates and certifies the engine-drive project junction. Keep custom report and
temp roots under that junction; use fresh names to preserve earlier evidence.

```powershell
$frameworkQaRoot = "$env:UNREAL_ENGINE_ROOT/HorizonFrameworkDemo"
$env:KANOBUILD_QA_WORKSPACE = $frameworkQaRoot
$env:KANOBUILD_TEST_REPORT_ROOT_DIRECTORY = "$frameworkQaRoot/Intermediate/q59/r2"
$env:KANOBUILD_TEST_RESULT_REPORT_DIRECTORY = "$env:KANOBUILD_TEST_REPORT_ROOT_DIRECTORY/Result"
$env:KANO_RENDER_REPORT_ROOT = $env:KANOBUILD_TEST_REPORT_ROOT_DIRECTORY
$env:KANOBUILD_GAUNTLET_TEMP_DIR = "$frameworkQaRoot/Intermediate/q59/t2"
$env:KANOBUILD_GAUNTLET_TEST_SUITE = 'full'
$env:KANOBUILD_GAUNTLET_TEST_NODE_NAME = 'HorizonFrameworkDemoTest'
$env:KANOBUILD_ALLOW_EXTERNAL_GAUNTLET_TEST_NODE = '1'
$env:KANOBUILD_GAUNTLET_ADDITIONAL_COMMAND_LINE = '-ini:EditorPerProjectUserSettings:[/Script/ModelContextProtocol.ModelContextProtocolSettings]:bAutoStartServer=False'
$env:KANOBUILD_SKIP_TAR = '1'
pixi run run-win64-editor-gauntlet-test-no-coverage
```

The configured full filter is `Plugin.HorizonFramework`, with a 3000-second
timeout. The C# test node keeps this default and accepts an explicit `MaxDuration`
through `KANOBUILD_GAUNTLET_EXTRA_ARGS`. Do not inject competing `ExecCmds`.
The MCP setting above changes only this validation process's configuration.

## Development Package

The standalone task compiles the Win64 Game target, cooks content, creates Pak
files, stages the package, and archives the resulting directory.

```powershell
$env:KANOBUILD_SKIP_ARCHIVE_PLATFORM_CLEAN = '1'
$env:KANOBUILD_EXTRA_BUILDCOOKRUN_ARGUMENTS = "-stagingdirectory=$frameworkProjectRoot/Saved/StagedBuilds/UE59-20261111-b"
pixi run build-win64-standalone-development
```

## Local Evidence

Final validation on 2026-11-11 passed Visual Studio generation, the Win64
Development Editor build, all 43 full-suite tests, and Development Game compilation,
cook, Pak, stage, and archive. The final suite reported 43 clean successes, zero
warnings, zero failures, and zero skipped tests. The final cook reported zero
errors and zero warnings.

The initial run had one successful test with a warning and one cook warning from
the stale default GameMode path. Its exact prefix was corrected to the tracked
`Content/HorizonFrameworkDemo/Blueprints/GameMode/BP_MyGameMode.uasset` asset without
resaving the asset. The complete suite and package were rerun after that correction.

Evidence is under `Intermediate/q59/`:

- `gen.log` and `editor.log` contain successful generation and Editor build results.
- `tests-final.log` records the final suite run, which exited 0 in 68.43 seconds.
- `r2/Result/index.json` contains the final 43-test counts.
- `package-final.log` records packaging, which exited 0 in 159.88 seconds.
- `artifact-hashes.json` records matching built, staged, and archived Game executable hashes.
- Initial `tests.log`, `package.log`, and `r1/Result/index.json` remain available.

The three final Game executables have SHA-256
`26ceba9b4874b6127c45ca7e6ae6a6f22b88b89eb2619c86f49b640bf19f895f`.

The build selected MSVC 14.50.35740 and Windows SDK 10.0.26100.0. Runtime source
`006e1c2` and editor source `74137dc` compiled unchanged. Shipping, other target
platforms, and a packaged executable launch remain unverified. No release was
published by this local workflow.

The existing Automation routing and module contract checks passed, as did all ten
report-verifier cases and `git diff --check`. KOG hygiene reported eight
pre-existing shell executable-mode issues and missing LF attributes, with zero
LF content issues. These unrelated policies were left unchanged. An explicit
timeout override was not separately exercised; the validated full suite used
the configured 3000-second default.
