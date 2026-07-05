param(
    [string]$Path,

    [switch]$AsObject
)

$validationRequiredItems = @(
    "README.md",
    "AGENTS.md",
    "02 Daily",
    "05 Knowledge"
)

$writableRoots = @(
    "02 Daily",
    "03 Projects",
    "05 Knowledge"
)

function New-ErrorResult {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ErrorCode,

        [Parameter(Mandatory = $true)]
        [string]$Message
    )

    return [ordered]@{
        status = "error"
        error_code = $ErrorCode
        message = $Message
    }
}

function Resolve-VaultPath {
    param(
        [string]$RequestedPath
    )

    if (-not [string]::IsNullOrWhiteSpace($RequestedPath)) {
        if (-not (Test-Path -LiteralPath $RequestedPath -PathType Container)) {
            throw "Path does not exist or is not a directory: $RequestedPath"
        }

        return (Resolve-Path -LiteralPath $RequestedPath).ProviderPath
    }

    $resolvedOutput = & "$PSScriptRoot\get-life-os-path.ps1" 2>$null
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace(($resolvedOutput | Select-Object -First 1))) {
        throw "Could not resolve a valid Life OS vault path."
    }

    return ($resolvedOutput | Select-Object -First 1).ToString().Trim()
}

try {
    $resolvedPath = Resolve-VaultPath -RequestedPath $Path

    $directorySpecs = [ordered]@{
        "00 System" = @{
            role = "system_docs"
            purpose = "system notes, navigation, naming rules, workflow instructions"
            writable = $false
            must_exist_for_validation = $false
            if_missing_policy = "ignore"
        }
        "01 Inbox" = @{
            role = "external_intake"
            purpose = "external intake and unprocessed material"
            writable = $false
            must_exist_for_validation = $false
            if_missing_policy = "ignore"
        }
        "02 Daily" = @{
            role = "daily_capture"
            purpose = "same-day notes, temporary summaries, not-yet-distilled content"
            writable = $true
            must_exist_for_validation = $true
            if_missing_policy = "block_vault_validation"
        }
        "03 Projects" = @{
            role = "project_context"
            purpose = "content strongly tied to a project goal or deliverable"
            writable = $true
            must_exist_for_validation = $false
            if_missing_policy = "block_writes_to_missing_root"
        }
        "04 Areas" = @{
            role = "long_term_areas"
            purpose = "long-term responsibilities and ongoing domains"
            writable = $false
            must_exist_for_validation = $false
            if_missing_policy = "ignore"
        }
        "05 Knowledge" = @{
            role = "reusable_knowledge"
            purpose = "reusable methods, principles, and distilled knowledge"
            writable = $true
            must_exist_for_validation = $true
            if_missing_policy = "block_vault_validation"
        }
        "06 Resources" = @{
            role = "external_reference"
            purpose = "external references, excerpts, examples, and raw materials"
            writable = $false
            must_exist_for_validation = $false
            if_missing_policy = "ignore"
        }
        "07 Archive" = @{
            role = "archive"
            purpose = "completed, inactive, or obsolete content"
            writable = $false
            must_exist_for_validation = $false
            if_missing_policy = "ignore"
        }
        "90 Templates" = @{
            role = "templates"
            purpose = "templates and reusable fixed structures"
            writable = $false
            must_exist_for_validation = $false
            if_missing_policy = "ignore"
        }
        "99 Assets" = @{
            role = "assets"
            purpose = "images, pdfs, exports, and other binary assets"
            writable = $false
            must_exist_for_validation = $false
            if_missing_policy = "ignore"
        }
    }

    $directoryRoles = [ordered]@{}
    foreach ($entry in $directorySpecs.GetEnumerator()) {
        $directoryPath = Join-Path -Path $resolvedPath -ChildPath $entry.Key
        $directoryRoles[$entry.Key] = [ordered]@{
            role = $entry.Value.role
            purpose = $entry.Value.purpose
            writable = [bool]$entry.Value.writable
            must_exist_for_validation = [bool]$entry.Value.must_exist_for_validation
            exists_in_current_vault = (Test-Path -LiteralPath $directoryPath -PathType Container)
            if_missing_policy = $entry.Value.if_missing_policy
        }
    }

    $missingWriteTargets = @(
        $writableRoots | Where-Object {
            -not (Test-Path -LiteralPath (Join-Path -Path $resolvedPath -ChildPath $_) -PathType Container)
        }
    )

    $missingWriteTargetsPolicy = if ($missingWriteTargets.Count -eq 0) {
        "all_writable_roots_available"
    }
    else {
        "Valid vault; do not write to missing writable roots. Missing roots require explicit creation support before writes. Missing: $($missingWriteTargets -join ', ')"
    }

    $result = [ordered]@{
        status = "success"
        taxonomy = [ordered]@{
            generated_at = (Get-Date -Format o)
            vault_path = $resolvedPath
            validation_required_items = $validationRequiredItems
            writable_roots = $writableRoots
            directory_roles = $directoryRoles
            default_fallback_directory = "02 Daily"
            allow_auto_create_project_subdirs = $false
            missing_write_targets_policy = $missingWriteTargetsPolicy
        }
    }
}
catch {
    $result = New-ErrorResult -ErrorCode "taxonomy_path_resolution_failed" -Message $_.Exception.Message
}

if ($AsObject) {
    [pscustomobject]$result
    exit 0
}

$result | ConvertTo-Json -Depth 8
if ($result.status -eq "error") {
    exit 1
}
