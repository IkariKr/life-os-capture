param(
    [Parameter(Mandatory = $true)]
    [string]$Path,

    [ValidateSet("Process", "User")]
    [string]$Scope = "User"
)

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

if ($Scope -eq "User") {
    [Environment]::SetEnvironmentVariable("LIFE_OS_PATH", $resolvedPath, "User")
    Write-Output "LIFE_OS_PATH saved for current process and user profile: $resolvedPath"
    exit 0
}

Write-Output "LIFE_OS_PATH saved for current process only: $resolvedPath"
