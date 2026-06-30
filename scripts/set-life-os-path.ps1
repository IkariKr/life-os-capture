param(
    [Parameter(Mandatory = $true)]
    [string]$Path,

    [ValidateSet("Process", "User")]
    [string]$Scope = "User"
)

$skillRoot = Split-Path -Parent $PSScriptRoot
$localConfigDirectory = Join-Path -Path $skillRoot -ChildPath ".local"
$localPathFile = Join-Path -Path $localConfigDirectory -ChildPath "life-os-path.txt"

if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
    throw "Path does not exist or is not a directory: $Path"
}

$resolvedPath = (Resolve-Path -LiteralPath $Path).ProviderPath

$requiredItems = @(
    "README.md",
    "AGENTS.md",
    "02 Daily",
    "05 Knowledge"
)

$missingItems = @()

foreach ($item in $requiredItems) {
    $candidate = Join-Path -Path $resolvedPath -ChildPath $item
    if (-not (Test-Path -LiteralPath $candidate)) {
        $missingItems += $item
    }
}

if ($missingItems.Count -gt 0) {
    throw ("The provided path does not look like a valid Life OS vault. Missing: " + ($missingItems -join ", "))
}

$env:LIFE_OS_PATH = $resolvedPath

if (-not (Test-Path -LiteralPath $localConfigDirectory -PathType Container)) {
    New-Item -Path $localConfigDirectory -ItemType Directory -Force | Out-Null
}

Set-Content -LiteralPath $localPathFile -Value $resolvedPath -Encoding UTF8

if ($Scope -eq "User") {
    [Environment]::SetEnvironmentVariable("LIFE_OS_PATH", $resolvedPath, "User")
    Write-Output "LIFE_OS_PATH saved for current process, user profile, and local fallback: $resolvedPath"
    exit 0
}

Write-Output "LIFE_OS_PATH saved for current process and local fallback: $resolvedPath"
