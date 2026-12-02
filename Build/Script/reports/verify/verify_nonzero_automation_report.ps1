[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateNotNullOrEmpty()]
    [string]$ReportPath,

    [string]$RequiredCaseList = "",

    [ValidateRange(1, [int]::MaxValue)]
    [int]$MinimumExecutedCount = 1
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = "Stop"

function Test-IsIntegerCounter {
    param(
        [AllowNull()]
        [object]$Value
    )

    if ($null -eq $Value) {
        return $false
    }

    return (
        $Value -is [byte] -or
        $Value -is [sbyte] -or
        $Value -is [int16] -or
        $Value -is [uint16] -or
        $Value -is [int32] -or
        $Value -is [uint32] -or
        $Value -is [int64] -or
        $Value -is [uint64]
    )
}

$requiredCounters = @(
    "succeeded",
    "succeededWithWarnings",
    "failed",
    "notRun",
    "inProcess"
)

try {
    if (-not (Test-Path -LiteralPath $ReportPath -PathType Leaf)) {
        throw "report file is missing"
    }

    try {
        $reportText = [System.IO.File]::ReadAllText($ReportPath)
    }
    catch {
        throw "report file could not be read"
    }

    try {
        $report = $reportText | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw "report is malformed JSON"
    }

    if ($null -eq $report) {
        throw "report is malformed JSON"
    }

    $counterValues = @{}
    [decimal]$selectedCount = 0
    foreach ($counterName in $requiredCounters) {
        $counterProperties = @(
            $report.PSObject.Properties | Where-Object { $_.Name -ceq $counterName }
        )
        if ($counterProperties.Count -ne 1) {
            throw "required counter '$counterName' is missing"
        }

        $counterValue = $counterProperties[0].Value
        if (-not (Test-IsIntegerCounter -Value $counterValue)) {
            throw "required counter '$counterName' must be a non-negative integer"
        }
        if ($counterValue -lt 0) {
            throw "required counter '$counterName' must be a non-negative integer"
        }

        [decimal]$normalizedValue = $counterValue
        $counterValues[$counterName] = $normalizedValue
        $selectedCount += $normalizedValue
    }

    if ($selectedCount -eq 0) {
        throw "selected test count is zero"
    }

    $unfinishedCounters = @("failed", "notRun", "inProcess")
    foreach ($counterName in $unfinishedCounters) {
        if ($counterValues[$counterName] -gt 0) {
            throw "automation report has incomplete or failed results: failed=$($counterValues['failed']) notRun=$($counterValues['notRun']) inProcess=$($counterValues['inProcess'])"
        }
    }

    if ($selectedCount -lt $MinimumExecutedCount) {
        throw "automation report has $selectedCount executed cases, expected at least $MinimumExecutedCount"
    }

    if ($RequiredCaseList) {
        $testsProperty = $report.PSObject.Properties["tests"]
        if ($null -eq $testsProperty -or $testsProperty.Value -isnot [array]) {
            throw "report has no test inventory for required cases"
        }

        $successfulCases = @($testsProperty.Value | Where-Object { $_.state -ceq "Success" } |
            ForEach-Object { $_.fullTestPath })
        if ($successfulCases.Count -ne $selectedCount -or
                @($successfulCases | Sort-Object -Unique).Count -ne $selectedCount) {
            throw "successful case inventory does not match the report counters"
        }
        foreach ($requiredCase in $RequiredCaseList.Split(",")) {
            if ($requiredCase -cnotin $successfulCases) {
                throw "required automation case did not succeed: $requiredCase"
            }
        }
    }
}
catch {
    [Console]::Error.WriteLine("[nonzero-automation-report] FAIL: {0}", $_.Exception.Message)
    exit 1
}

$invariantCulture = [System.Globalization.CultureInfo]::InvariantCulture
$summary = "selected={0} succeeded={1} succeededWithWarnings={2} failed={3} notRun={4} inProcess={5}" -f @(
    $selectedCount.ToString("0", $invariantCulture),
    $counterValues["succeeded"].ToString("0", $invariantCulture),
    $counterValues["succeededWithWarnings"].ToString("0", $invariantCulture),
    $counterValues["failed"].ToString("0", $invariantCulture),
    $counterValues["notRun"].ToString("0", $invariantCulture),
    $counterValues["inProcess"].ToString("0", $invariantCulture)
)
[Console]::Out.WriteLine("[nonzero-automation-report] PASS: {0}", $summary)
exit 0
