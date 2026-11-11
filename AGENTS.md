# AGENTS.md — HorizonFrameworkDemo

Unreal Engine 5.9 plugin demo project. Build/test via `Build/Script/` local overrides and `Build/Base/Script/` shared scripts.

## Quick Start

Initialize the pinned submodules from the repository root:
```sh
git submodule update --init --recursive
```

## Build Commands

Use the shared Pixi manifest from the repository root. Set the engine only in the
current process; ambient `UNREAL_ENGINE_ROOT` may point at another source checkout.

```powershell
$env:UNREAL_ENGINE_ROOT = 'H:/EpicGames/Installed/UE_5.9'
$env:KANOBUILD_PROJECT_ROOT = (Get-Location).Path.Replace('\', '/')
$env:PROJECT_NAME = 'HorizonFrameworkDemo'
$env:PROJECT_BRANCH = 'dev/5.9'
$env:KANOBUILD_SKIP_SUBST = '1'
pixi run --manifest-path Build/Base/pixi.toml build-win64-editor-development
pixi run --manifest-path Build/Base/pixi.toml build-win64-standalone-development
pixi run --manifest-path Build/Base/pixi.toml build-win64-plugin-shipping
```

`PROJECT_NAME` comes from `HorizonFrameworkDemo.uproject`, even when the checkout
directory is named `HorizonFrameworkDemo2`. Leave `KANOBUILD_UBT_ARGS` and
`PROJECT_UBT_ARGS` unset so Unreal selects its supported compiler.

After changing engines, regenerate Visual Studio project files with the selected
engine's UnrealBuildTool. UE 5.9 generates ignored `.sln` and `.slnx` files.
The Automation C# project imports generated `.csproj.props`, prefers UBT's
`EngineDir`, then falls back to `UNREAL_ENGINE_ROOT`. Installed engines use
prebuilt AutomationTool DLLs automatically.

See `docs/installed-engine-upgrade-sop.md` for the validated installed-engine
commands, evidence locations, and remaining validation limits.

## Test Commands

**Run full test suite:**
```powershell
$env:KANOBUILD_GAUNTLET_TEST_SUITE = 'full'
$env:KANOBUILD_GAUNTLET_TEST_NODE_NAME = 'HorizonFrameworkDemoTest'
$env:KANOBUILD_ALLOW_EXTERNAL_GAUNTLET_TEST_NODE = '1'
pixi run --manifest-path Build/Base/pixi.toml run-win64-editor-gauntlet-test-no-coverage
```

The full suite routes to `Plugin.HorizonFramework` with a 3000-second timeout.
The C# node keeps that default and accepts `KANOBUILD_GAUNTLET_EXTRA_ARGS=-MaxDuration=<seconds>`.
Do not inject competing `ExecCmds`; the semantic suite owns the Automation command.
The shared wrapper creates a certified project junction on the engine drive.
Keep custom Gauntlet temp, user, and report roots under that junction to preserve
Unreal's relative runtime paths. Disable MCP auto-start for a validation run with
`KANOBUILD_GAUNTLET_ADDITIONAL_COMMAND_LINE=-ini:EditorPerProjectUserSettings:[/Script/ModelContextProtocol.ModelContextProtocolSettings]:bAutoStartServer=False`.

Available tests (from `Plugins/HorizonFrameworkPlugin/Source/HorizonFramework/Private/Test/`):
- `Plugin.HorizonFramework`

## Code Style & Conventions

### Naming (Unreal Standard)
- `U` prefix: UObject-derived classes
- `A` prefix: AActor-derived classes
- `S` prefix: Slate widgets
- `F` prefix: structs
- `E` prefix: enums
- `T` prefix: template types
- `b` prefix: bool variables (e.g., `bIsEnabled`)

### Includes & Headers
- Use `#pragma once` in all headers
- Include generated header **last**: `#include "<File>.generated.h"`
- In `.cpp`: include matching header first, then local module headers, then engine headers
- Prefer forward declarations in headers

### Types & Ownership
- Prefer Unreal types: `int32`, `uint8`, `float`, `FString`, `FName`, `FText`, `FVector2D`
- Use UE containers: `TArray`, `TMap`, `TOptional`
- For UObjects:
  - `TObjectPtr<T>` for owning UPROPERTY references (UE5)
  - `TWeakObjectPtr<T>` for weak references
  - `TSoftObjectPtr<T>` for soft asset references

### Error Handling & Logging
- Use UE assertion macros: `check`, `checkf` (fatal), `ensure`, `ensureMsgf` (non-fatal)
- Plugin logging category: `LogHorizonFramework`
- For editor warnings: `FMessageLog("HorizonFramework")`

### Threading & Constructor Safety
- Avoid constructor-time asset loading
- UWidget construction can happen off-game-thread in UE5
- Defer asset loads to safe runtime points (e.g., NativeConstruct, NativeOnInitialized)

### Formatting
- **Indentation:** 4 spaces (UTF-8, max line 120 chars)
- **YAML files:** 2 spaces
- See `.editorconfig` for baseline

## Module Structure

**HorizonFramework (Runtime)**
- Location: `Plugins/HorizonFrameworkPlugin/Source/HorizonFramework/`
- Public headers: `Public/`
- Private implementation: `Private/`

**Key Components:**
- `HorizonSceneSystem`: scene stack and scene lifecycle management
- `HorizonSceneManagerLibrary`: blueprint-accessible scene manager helpers
- `HorizonSceneManagerProxy`: async/proxy access for scene operations

## Automation Tests

Tests are guarded by `WITH_DEV_AUTOMATION_TESTS`. When adding tests:
1. Follow existing pattern in `Plugins/HorizonFrameworkPlugin/Source/HorizonFramework/Private/Test/*.cpp`
2. Use `FAutomationTestBase` or `FSimpleAutomationTestBase`
3. Register with Unreal automation macros/specs
4. Name format: `Plugin.Category.PluginName.TestName`

## CI/CD

- Azure Pipelines: `.azure-pipelines/`
- Uses EpicGames templates (`verify-plugin-build.yml@templates`)
- UAT invoked via `RunUAT.*` in `Build/Base/Script/common.sh`

## Important Notes

- Prefer `Build/Script/` overrides first, then `Build/Base/Script/` shared scripts
- Shared scripts contain MSYS/Git-Bash conditionals (`OSTYPE == msys`)
- On Windows, run scripts from **Git Bash**
- No dedicated lint command; use IDE tooling for formatting
- No Cursor/Copilot rules found (`.cursorrules`, `.github/copilot-instructions.md`)

## Useful Paths

- Plugin descriptor: `Plugins/HorizonFrameworkPlugin/HorizonFrameworkPlugin.uplugin`
- Tests: `Plugins/HorizonFrameworkPlugin/Source/HorizonFramework/Private/Test/`
- Build scripts: `Build/Script/` (overrides) and `Build/Base/Script/` (shared)
- CI config: `.azure-pipelines/`
