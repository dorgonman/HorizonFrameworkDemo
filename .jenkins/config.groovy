// HorizonFrameworkDemo — Jenkins Shared Library consumer configuration
// This file is thin: project-specific values only. All orchestration lives in the shared library.

def projectConfig() {
    return [
        // === Required (unrealConfig will fail-fast if missing) ===
        projectRoot:        '.',
        sharedLibraryName:   'kano-jenkins-unreal-pipeline-library',

        // === Agent Selection ===
        windowsAgentLabel:   'windows && unreal',
        macAgentLabel:       'mac && unreal',
        linuxAgentLabel:     'linux && unreal',

        // === Producer/aggregate routing labels (optional overrides) ===
        // Use these to route specific producer types to separate agent pools.
        // If unset, fall back to the base labels above.
        // Standalone producers:
        // UE 5.9 builds must land on an agent that actually has the UE 5.9 engine
        // installed. The shared library rotates Win64 targets across every online
        // node that matches the label, and windowsbuilder01 only registers UE 5.8
        // in its LauncherInstalled.dat, so a UE 5.9 target scheduled there fails
        // to resolve the engine root (Jenkins HorizonRPGDemo Build/Shipping #105:
        // "Unable to resolve Unreal Engine root ... EngineAssociation=5.9").
        // The 'ue59' label marks the agent that provides the UE 5.9 installation.
        // Win64 builds run on any UE 5.9 capable agent. Both Windows agents
        // (PC-TiffanyHo and windowsbuilder01) provide UE 5.9 now, so the label
        // stays on the generic expression and the shared library can rotate
        // the Win64 targets across both of them.
        //
        // The engine resolver fails closed when an agent cannot provide the
        // requested EngineAssociation, so an agent that loses its UE 5.9 install
        // shows up as a loud build failure instead of a silent downgrade.
        // The UE 5.9 Win64 lanes (standalone, server and plugin) run on the agent
        // that provides the full toolchain: UE 5.9 plus the OpenCppCoverage
        // producer. The other Windows agent has UE 5.9 but no coverage producer,
        // so its coverage preflight fails closed with
        // "Coverage producer preflight failed: OpenCppCoverage not found for required
        // coverage policy" (Jenkins HorizonQuestDemo Build/Development #117).
        // The "ue59-build" label marks that agent. The Android, Mac and iOS plugin
        // targets keep their own agent labels and are unaffected by this pin.
        // Win64 builds run on any UE 5.9 capable agent. Both Windows agents
        // (PC-TiffanyHo and windowsbuilder01) provide UE 5.9 and the coverage
        // producer now, so the shared library can rotate the Win64 targets
        // across both of them.
        //
        // The engine resolver and the coverage preflight both fail closed when an
        // agent cannot provide what the build needs, so a missing engine or a
        // missing coverage producer shows up as a loud build failure instead of a
        // silent downgrade.
        win64StandaloneAgentLabel: 'windows && unreal',   // Win64 standalone/server/plugin agents
        macStandaloneAgentLabel:   '',   // override for Mac standalone builds; '' = use macAgentLabel
        linuxStandaloneAgentLabel: '',   // override for Linux standalone builds; '' = use linuxAgentLabel
        // UGS producers:
        win64UgsAgentLabel:       'windows && unreal && ugs',
        macUgsAgentLabel:         'mac && unreal',
        linuxUgsAgentLabel:       'linux && unreal',

        // === Consumer metadata ===
        scriptRoot:         'Build',
        reportRoot:         'Intermediate/BuildPackage',
        slug:               'HorizonFrameworkDemo',
        scmCredentialId:    'dorgonman_azuredevops',
        macLoginKeychainCredentialId: 'MAC_LOGIN_USER',
        workspaceSlot:      'Package',
        win64SharedWorkspaceRoot: 'C:/Mount/s/jenkins_ws/HorizonPlugin',
        macSharedWorkspaceRoot: '/Users/Shared/KanoHorizonia/Jenkins/workspaces/HorizonPlugin',
        linuxSharedWorkspaceRoot: '/var/jenkins/home/_ws/HorizonPlugin',

        // === Build Intermediate Paths ===
        // Resolved relative to projectRoot at runtime; exported as env vars by unrealPipeline
        buildArchiveArtifactRoot: 'Intermediate/BuildArchive',
        buildPackageArtifactRoot: 'Intermediate/BuildPackage',
        buildPluginArtifactRoot: 'Intermediate/BuildPlugin',
        buildUgsArtifactRoot:    'Intermediate/BuildUGS',

        // === build toggles ===
        bCleanSCM:          false,
        bBuildStandaloneWin64: true,
        bBuildServerWin64:  false,
        bBuildPluginWin64:  false,
        bBuildStandaloneAndroid: false,
        bBuildServerAndroid: false,
        bBuildStandaloneMac: false,
        bBuildServerMac:    false,
        bBuildStandaloneLinux: false,
        bBuildServerLinux:  false,
        bBuildStandaloneIOS: false,
        bBuildServerIOS:    false,
        bBuildStandaloneXSX: false,
        bBuildServerXSX:    false,
        bBuildStandalonePS5: false,
        bBuildServerPS5:    false,
        bBuildStandaloneSwitch2: false,
        bBuildServerSwitch2: false,

        // === UGS phase toggles ===
        bRunBuildPhase:         true,
        bBuildUGSStageWin64:    true,
        bBuildUGSStageMac:      true,
        bBuildUGSStageLinux:    false,
        bEnableUgsScmPolling:   true,
        ugsPollScmSpec:         'H H * * *',
        bSkipScheduledUgsWhenNoCodeChange: true,
        bRunAggregatePhase:     false,  // Set to true to enable Job D aggregate stage
        bRunPrepareDeployPhase: false,
        bRunDeployPhase:        false,
        bPrepareNuGetPackage:   false,
        bDeployNuGetPackage:    false,
        bDeployPerforce:        false,
        nugetFeed:              'https://api.nuget.org/v3/index.json',

        // === Aggregate stage (Job D) ===
        // Workspace for UGS aggregation / NuGet / deploy. Use a deploy-capable label, not a physical node name.
        ugsDeployAgentLabel:    'windows && unreal && deploy',
        macDeployAgentLabel:    'mac && unreal && deploy',
        iosAgentLabel:          'mac && unreal',
        gpuTestAgentLabel:      'windows && unreal && gpu',

        // AutoSDK target builds. Linux target is cross-compiled through Windows AutoSDK;
        // linuxAgentLabel remains reserved for Linux host agents.
        autoSdkAgentLabel:      'windows && unreal && autosdk',
        androidAgentLabel:      'windows && unreal && autosdk',
        linuxTargetAgentLabel:  'windows && unreal && autosdk',
        linuxTargetHostPlatform: 'Win64',
        ps5AgentLabel:          'windows && unreal && autosdk',
        xsxAgentLabel:          'windows && unreal && autosdk',
        switch2AgentLabel:      'windows && unreal && autosdk',

        bRunBuildGraphAggregation: false,

        // === Test + Coverage ===
        bRunTestWin64Standalone: true,
        gauntletTestSuite:   'runtime',
        automationTestFailurePolicy: 'fail',
        coverageFormat:     ['xml', 'html'],
        coverageProvider:   'opencppcoverage',
        buildConfiguration: 'Development',
        bDeploySentrySymbols: false,
        bDeploySentryForeignUnrealEngineSymbols: false,
        bCopyPreCompileEngine: true,
        preArchiveCopyStep: 'Default',
        sentryCredentialId: 'SENTRY_AUTH_INFO',
        sentryOrg: 'kanohorizonia',
        sentryProject: 'horizonframeworkdemo',
        sentryForeignProject: 'unrealengine',
        sentryEnvironment: 'dev',
        bDeployUnrealHordeServer: false,
        unrealHordeServer:  'http://unrealhorde.local/',
        hordeToken:        '',  // Set via HORDE_TOKEN Jenkins parameter; empty here
        hordeGitStreamRepo: 'https://dev.azure.com/kanohorizonia/UEHorizonPlugin/_git/HorizonFrameworkDemo',  // Repo URL for Horde stream ID (without trailing .git)

        // === Plugin Validation ===
        // Plugin validation is opt-in in the shared library. This PluginDemo project enables it explicitly.
        bValidatePlugins:   false,
        pluginName:         'HorizonFrameworkPlugin',
        pluginValidationPaths: [
            'Plugins/HorizonFrameworkPlugin/HorizonFrameworkPlugin.uplugin',
        ],
        pluginValidationIncludeRegex: '^Plugins/.*\\.uplugin$',
        pluginValidationExcludeRegex: '^Plugins/Marketplace/',

        // === Consumer metadata ===
        projectName:        'HorizonFrameworkDemo',
        uprojectPath:       'HorizonFrameworkDemo.uproject',
    ]
}

return this
