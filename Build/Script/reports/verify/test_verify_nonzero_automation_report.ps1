Set-StrictMode -Version 2.0
$ErrorActionPreference = "Stop"

$scriptDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
$verifierPath = Join-Path $scriptDirectory "verify_nonzero_automation_report.ps1"
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) (
    "hfw-nonzero-automation-report-{0}" -f [System.Guid]::NewGuid().ToString("N")
)

function Get-CurrentPowerShellExecutable {
    $executableName = "powershell.exe"
    if ($PSVersionTable.PSEdition -eq "Core") {
        $executableName = "pwsh.exe"
    }

    $executablePath = Join-Path $PSHOME $executableName
    if (Test-Path -LiteralPath $executablePath -PathType Leaf) {
        return $executablePath
    }

    throw "unable to resolve the current PowerShell executable"
}

function Write-Fixture {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        [string]$Content
    )

    $utf8WithoutBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $utf8WithoutBom)
}

function Invoke-Verifier {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ReportPath,

        [string]$RequiredCaseList = "",

        [int]$MinimumExecutedCount = 1
    )

    $arguments = @(
        "-NoLogo",
        "-NoProfile",
        "-NonInteractive",
        "-ExecutionPolicy", "Bypass",
        "-File", $script:verifierPath,
        "-ReportPath", $ReportPath,
        "-MinimumExecutedCount", "$MinimumExecutedCount"
    )
    if ($RequiredCaseList) {
        $arguments += @("-RequiredCaseList", $RequiredCaseList)
    }

    $savedErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        $output = & $script:powerShellExecutable @arguments 2>&1
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $savedErrorActionPreference
    }

    $outputText = ($output | ForEach-Object { $_.ToString() }) -join [Environment]::NewLine
    return [PSCustomObject]@{
        ExitCode = $exitCode
        Output = $outputText
    }
}

function Assert-VerifierResult {
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$Case,

        [Parameter(Mandatory = $true)]
        [PSCustomObject]$Result
    )

    if ($Case.ShouldPass) {
        if ($Result.ExitCode -ne 0) {
            throw "case '$($Case.Name)' exited $($Result.ExitCode): $($Result.Output)"
        }
        if ($Result.Output -notlike "*$($Case.Summary)*") {
            throw "case '$($Case.Name)' omitted summary '$($Case.Summary)': $($Result.Output)"
        }
    }
    else {
        if ($Result.ExitCode -eq 0) {
            throw "case '$($Case.Name)' unexpectedly passed: $($Result.Output)"
        }
        if ($Case["Error"] -and $Result.Output -notlike "*$($Case['Error'])*") {
            throw "case '$($Case.Name)' omitted error '$($Case['Error'])': $($Result.Output)"
        }
    }
}

if (-not (Test-Path -LiteralPath $verifierPath -PathType Leaf)) {
    [Console]::Error.WriteLine("[nonzero-automation-report-test] FAIL: verifier script is missing")
    exit 1
}

$powerShellExecutable = Get-CurrentPowerShellExecutable
$cases = @(
    @{
        Name = "missing report"
        Content = $null
        ShouldPass = $false
    },
    @{
        Name = "malformed report"
        Content = '{"succeeded":'
        ShouldPass = $false
    },
    @{
        Name = "absent counters"
        Content = '{"succeeded":0,"succeededWithWarnings":0,"failed":0,"notRun":0}'
        ShouldPass = $false
    },
    @{
        Name = "zero selected tests"
        Content = '{"succeeded":0,"succeededWithWarnings":0,"failed":0,"notRun":0,"inProcess":0}'
        ShouldPass = $false
    },
    @{
        Name = "non-numeric counter"
        Content = '{"succeeded":"1","succeededWithWarnings":0,"failed":0,"notRun":0,"inProcess":0}'
        ShouldPass = $false
    },
    @{
        Name = "negative counter"
        Content = '{"succeeded":-1,"succeededWithWarnings":0,"failed":2,"notRun":0,"inProcess":0}'
        ShouldPass = $false
    },
    @{
        Name = "fractional counter"
        Content = '{"succeeded":1.5,"succeededWithWarnings":0,"failed":0,"notRun":0,"inProcess":0}'
        ShouldPass = $false
    },
    @{
        Name = "one success"
        Content = '{"succeeded":1,"succeededWithWarnings":0,"failed":0,"notRun":0,"inProcess":0}'
        ShouldPass = $true
        Summary = "selected=1 succeeded=1 succeededWithWarnings=0 failed=0 notRun=0 inProcess=0"
    },
    @{
        Name = "one failure"
        Content = '{"succeeded":0,"succeededWithWarnings":0,"failed":1,"notRun":0,"inProcess":0}'
        ShouldPass = $false
        Error = "failed=1 notRun=0 inProcess=0"
    },
    @{
        Name = "historical 28 plus 1"
        Content = '{"succeeded":28,"succeededWithWarnings":0,"failed":1,"notRun":0,"inProcess":0}'
        ShouldPass = $false
        Error = "failed=1 notRun=0 inProcess=0"
    },
    @{
        Name = "skipped test"
        Content = '{"succeeded":1,"succeededWithWarnings":0,"failed":0,"notRun":1,"inProcess":0}'
        ShouldPass = $false
        Error = "notRun=1"
    },
    @{
        Name = "running test"
        Content = '{"succeeded":1,"succeededWithWarnings":0,"failed":0,"notRun":0,"inProcess":1}'
        ShouldPass = $false
        Error = "inProcess=1"
    },
    @{
        Name = "missing required case"
        Content = '{"succeeded":1,"succeededWithWarnings":0,"failed":0,"notRun":0,"inProcess":0,"tests":[{"state":"Success","fullTestPath":"Plugin.Example.Unrelated"}]}'
        RequiredCaseList = "Plugin.Example.Required"
        ShouldPass = $false
        Error = "required automation case did not succeed: Plugin.Example.Required"
    },
    @{
        Name = "required case present"
        Content = '{"succeeded":1,"succeededWithWarnings":0,"failed":0,"notRun":0,"inProcess":0,"tests":[{"state":"Success","fullTestPath":"Plugin.Example.Required"}]}'
        RequiredCaseList = "Plugin.Example.Required"
        ShouldPass = $true
        Summary = "selected=1 succeeded=1 succeededWithWarnings=0 failed=0 notRun=0 inProcess=0"
    },
    @{
        Name = "partial suite"
        Content = '{"succeeded":3,"succeededWithWarnings":0,"failed":0,"notRun":0,"inProcess":0}'
        MinimumExecutedCount = 43
        ShouldPass = $false
        Error = "expected at least 43"
    },
    @{
        Name = "inflated counters"
        Content = '{"succeeded":2,"succeededWithWarnings":0,"failed":0,"notRun":0,"inProcess":0,"tests":[{"state":"Success","fullTestPath":"Plugin.Example.Required"}]}'
        RequiredCaseList = "Plugin.Example.Required"
        ShouldPass = $false
        Error = "successful case inventory does not match"
    }
)

$failureMessage = $null
$passedCaseCount = 0
try {
    [void](New-Item -ItemType Directory -Path $tempRoot)
    foreach ($case in $cases) {
        $reportPath = Join-Path $tempRoot (($case.Name -replace "[^A-Za-z0-9]+", "-") + ".json")
        if ($null -ne $case.Content) {
            Write-Fixture -Path $reportPath -Content $case.Content
        }

        $verifierArguments = @{ ReportPath = $reportPath; RequiredCaseList = $case["RequiredCaseList"] }
        if ($case.ContainsKey("MinimumExecutedCount")) {
            $verifierArguments.MinimumExecutedCount = $case.MinimumExecutedCount
        }
        $result = Invoke-Verifier @verifierArguments
        Assert-VerifierResult -Case $case -Result $result
        $passedCaseCount++
        [Console]::Out.WriteLine("[nonzero-automation-report-test] PASS: {0}", $case.Name)
    }
}
catch {
    $failureMessage = $_.Exception.Message
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}

if ($null -ne $failureMessage) {
    [Console]::Error.WriteLine("[nonzero-automation-report-test] FAIL: {0}", $failureMessage)
    exit 1
}

[Console]::Out.WriteLine("[nonzero-automation-report-test] PASS: {0} cases", $passedCaseCount)
exit 0
