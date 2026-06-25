param()

$vaultPath = $env:LIFE_OS_PATH

if ([string]::IsNullOrWhiteSpace($vaultPath)) {
    Write-Error "LIFE_OS_PATH is not set. Ask the user for the Life OS absolute path, then run scripts/set-life-os-path.ps1."
    exit 1
}

if (-not (Test-Path -LiteralPath $vaultPath -PathType Container)) {
    Write-Error "LIFE_OS_PATH points to a missing directory: $vaultPath"
    exit 1
}

$requiredItems = @(
    "README.md",
    "AGENTS.md",
    "02 Daily",
    "05 Knowledge"
)

$missingItems = @()

foreach ($item in $requiredItems) {
    $candidate = Join-Path -Path $vaultPath -ChildPath $item
    if (-not (Test-Path -LiteralPath $candidate)) {
        $missingItems += $item
    }
}

if ($missingItems.Count -gt 0) {
    Write-Error ("LIFE_OS_PATH does not look like a valid Life OS vault. Missing: " + ($missingItems -join ", "))
    exit 1
}

$resolvedPath = (Resolve-Path -LiteralPath $vaultPath).ProviderPath
Write-Output $resolvedPath
