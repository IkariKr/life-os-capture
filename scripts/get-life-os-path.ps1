param()

$skillRoot = Split-Path -Parent $PSScriptRoot
$localPathFile = Join-Path -Path $skillRoot -ChildPath ".local\life-os-path.txt"

$requiredItems = @(
    "README.md",
    "AGENTS.md",
    "02 Daily",
    "05 Knowledge"
)

function Test-LifeOsVault {
    param(
        [AllowNull()]
        [AllowEmptyString()]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        [string]$Source
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return [pscustomobject]@{
            Source = $Source
            Valid = $false
            Path = $Path
            Error = "$Source is empty"
        }
    }

    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        return [pscustomobject]@{
            Source = $Source
            Valid = $false
            Path = $Path
            Error = "$Source points to a missing directory: $Path"
        }
    }

    $missingItems = @()

    foreach ($item in $requiredItems) {
        $candidate = Join-Path -Path $Path -ChildPath $item
        if (-not (Test-Path -LiteralPath $candidate)) {
            $missingItems += $item
        }
    }

    if ($missingItems.Count -gt 0) {
        return [pscustomobject]@{
            Source = $Source
            Valid = $false
            Path = $Path
            Error = "$Source does not look like a valid Life OS vault. Missing: $($missingItems -join ', ')"
        }
    }

    return [pscustomobject]@{
        Source = $Source
        Valid = $true
        Path = (Resolve-Path -LiteralPath $Path).ProviderPath
        Error = $null
    }
}

$candidates = @(
    [pscustomobject]@{ Source = "Process LIFE_OS_PATH"; Path = $env:LIFE_OS_PATH },
    [pscustomobject]@{ Source = "User LIFE_OS_PATH"; Path = [Environment]::GetEnvironmentVariable("LIFE_OS_PATH", "User") },
    [pscustomobject]@{ Source = "Machine LIFE_OS_PATH"; Path = [Environment]::GetEnvironmentVariable("LIFE_OS_PATH", "Machine") }
)

if (Test-Path -LiteralPath $localPathFile -PathType Leaf) {
    $candidates += [pscustomobject]@{
        Source = "local config $localPathFile"
        Path = (Get-Content -LiteralPath $localPathFile -Raw).Trim()
    }
}

$results = foreach ($candidate in $candidates) {
    Test-LifeOsVault -Path $candidate.Path -Source $candidate.Source
}

$validResult = $results | Where-Object { $_.Valid } | Select-Object -First 1

if ($validResult) {
    Write-Output $validResult.Path
    exit 0
}

$details = ($results | ForEach-Object { $_.Error }) -join "; "
Write-Error "Could not resolve a valid Life OS vault path. $details. Ask the user for the Life OS absolute path, then run scripts/set-life-os-path.ps1."
exit 1
