param(
    [Parameter(Mandatory = $true)]
    [string]$SourceRelativePath,

    [ValidateSet("Auto", "Project", "Knowledge")]
    [string]$PromoteTo = "Auto",

    [string]$ProjectName,

    [string]$Topic,

    [string]$Title,

    [string]$Path,

    [switch]$AsObject
)

function New-Result {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet("success", "blocked", "failed")]
        [string]$Status,

        [Parameter(Mandatory = $true)]
        [string]$Outcome,

        [string]$FailureCategory,

        [Parameter(Mandatory = $true)]
        [string]$Reason,

        [string]$PromoteKind,

        [string]$SourceRelativePathValue,

        [string]$TargetRelativePathValue,

        [bool]$SourcePreserved = $true
    )

    $payload = [ordered]@{
        status = $Status
        promote_result = [ordered]@{
            outcome = $Outcome
            reason = $Reason
            source_preserved = $SourcePreserved
        }
    }

    if (-not [string]::IsNullOrWhiteSpace($FailureCategory)) {
        $payload.promote_result.failure_category = $FailureCategory
    }
    if (-not [string]::IsNullOrWhiteSpace($PromoteKind)) {
        $payload.promote_result.promote_kind = $PromoteKind
    }
    if (-not [string]::IsNullOrWhiteSpace($SourceRelativePathValue)) {
        $payload.promote_result.source_relative_path = $SourceRelativePathValue.Replace("\", "/")
    }
    if (-not [string]::IsNullOrWhiteSpace($TargetRelativePathValue)) {
        $payload.promote_result.target_relative_path = $TargetRelativePathValue.Replace("\", "/")
    }

    return $payload
}

function Resolve-VaultPath {
    param([string]$RequestedPath)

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

function Normalize-RelativePath {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RelativePath
    )

    $normalized = $RelativePath.Replace("/", "\").TrimStart("\")
    if ([System.IO.Path]::IsPathRooted($normalized)) {
        throw "Source relative path must not be rooted."
    }
    if ($normalized -match '(^|\\)\.\.(\\|$)') {
        throw "Source relative path must stay inside the vault."
    }

    return $normalized
}

function Remove-Frontmatter {
    param([string]$Content)

    if ($Content -match '^(?s)---\r?\n.*?\r?\n---\r?\n?') {
        return $Content.Substring($Matches[0].Length)
    }

    return $Content
}

function Remove-Heading1 {
    param([string]$Content)

    $removed = $false
    $lines = foreach ($line in ($Content -split "\r?\n")) {
        if (-not $removed -and $line.StartsWith("# ")) {
            $removed = $true
            continue
        }

        $line
    }

    return (($lines -join "`r`n").Trim())
}

function Remove-LeadingMatchingHeading2 {
    param(
        [string]$Content,
        [string]$TargetTitle
    )

    if ([string]::IsNullOrWhiteSpace($TargetTitle)) {
        return $Content
    }

    $lines = $Content -split "\r?\n"
    $output = New-Object System.Collections.Generic.List[string]
    $removed = $false

    for ($index = 0; $index -lt $lines.Count; $index++) {
        $line = $lines[$index]
        if (-not $removed -and $line.Trim() -eq ("## " + $TargetTitle)) {
            $removed = $true

            while (($index + 1) -lt $lines.Count -and [string]::IsNullOrWhiteSpace($lines[$index + 1])) {
                $index++
            }

            continue
        }

        $output.Add($line)
    }

    return (($output -join "`r`n").Trim())
}

function Get-SourceNoteStem {
    param([string]$RelativePath)

    return [System.IO.Path]::GetFileNameWithoutExtension($RelativePath.Replace("/", "\"))
}

try {
    $resolvedPath = Resolve-VaultPath -RequestedPath $Path
    $normalizedSourcePath = Normalize-RelativePath -RelativePath $SourceRelativePath
    if (-not $normalizedSourcePath.StartsWith("02 Daily\", [System.StringComparison]::OrdinalIgnoreCase)) {
        $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "promote_not_allowed" -Reason "Phase 5 promote only supports source notes under 02 Daily." -SourceRelativePathValue $normalizedSourcePath
    }
    else {
        $reviewResult = & "$PSScriptRoot\get-life-os-review-candidates.ps1" -SourceRelativePath $normalizedSourcePath -Path $resolvedPath -AsObject
        if ($reviewResult.status -ne "success" -or $reviewResult.review.candidates.Count -eq 0) {
            $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "review_contract_failed" -Reason "Could not load a promotable review candidate." -SourceRelativePathValue $normalizedSourcePath
        }
        else {
            $candidate = $reviewResult.review.candidates[0]
            $promoteKind = $candidate.recommended_promote_kind
            $targetDirectory = $candidate.recommended_target_directory

            if ($PromoteTo -eq "Project") {
                $promoteKind = "promote-daily-to-project"
                $targetDirectory = "03 Projects"
            }
            elseif ($PromoteTo -eq "Knowledge") {
                $promoteKind = "promote-daily-to-knowledge"
                $targetDirectory = "05 Knowledge"
            }

            if ($candidate.review_status -notin @("promote_to_project", "promote_to_knowledge")) {
                $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "promote_not_allowed" -Reason "Review status $($candidate.review_status) is not directly promotable." -PromoteKind $promoteKind -SourceRelativePathValue $normalizedSourcePath
            }
            elseif ($PromoteTo -eq "Project" -and $candidate.review_status -ne "promote_to_project") {
                $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "promote_not_allowed" -Reason "Review result does not support direct project promotion." -PromoteKind $promoteKind -SourceRelativePathValue $normalizedSourcePath
            }
            elseif ($PromoteTo -eq "Knowledge" -and $candidate.review_status -ne "promote_to_knowledge") {
                $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "promote_not_allowed" -Reason "Review result does not support direct knowledge promotion." -PromoteKind $promoteKind -SourceRelativePathValue $normalizedSourcePath
            }
            else {
                $resolvedProjectName = if (-not [string]::IsNullOrWhiteSpace($ProjectName)) { $ProjectName } else { $candidate.related_project_note }
                $resolvedTitle = if (-not [string]::IsNullOrWhiteSpace($Title)) { $Title } elseif (-not [string]::IsNullOrWhiteSpace($Topic)) {
                    if ($promoteKind -eq "promote-daily-to-project" -and -not [string]::IsNullOrWhiteSpace($resolvedProjectName)) {
                        "$resolvedProjectName - $Topic"
                    }
                    else {
                        $Topic
                    }
                }
                else {
                    if ($promoteKind -eq "promote-daily-to-project" -and -not [string]::IsNullOrWhiteSpace($resolvedProjectName) -and -not [string]::IsNullOrWhiteSpace($candidate.suggested_title)) {
                        "$resolvedProjectName - $($candidate.suggested_title)"
                    }
                    else {
                        $candidate.suggested_title
                    }
                }

                if ($promoteKind -eq "promote-daily-to-project" -and [string]::IsNullOrWhiteSpace($resolvedProjectName)) {
                    $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "missing_required_promote_input" -Reason "Project promotion requires a stable project target." -PromoteKind $promoteKind -SourceRelativePathValue $normalizedSourcePath
                }
                elseif ([string]::IsNullOrWhiteSpace($resolvedTitle)) {
                    $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "missing_required_promote_input" -Reason "Promotion requires a stable target title." -PromoteKind $promoteKind -SourceRelativePathValue $normalizedSourcePath
                }
                else {
                    $sourceFullPath = Join-Path -Path $resolvedPath -ChildPath $normalizedSourcePath
                    $sourceContent = Get-Content -LiteralPath $sourceFullPath -Raw -Encoding UTF8
                    $sourceBody = Remove-LeadingMatchingHeading2 -Content (Remove-Heading1 -Content (Remove-Frontmatter -Content $sourceContent)) -TargetTitle $candidate.suggested_title
                    $sourceNoteStem = Get-SourceNoteStem -RelativePath $normalizedSourcePath
                    $promoteBody = "Promoted from [[${sourceNoteStem}]]."
                    if (-not [string]::IsNullOrWhiteSpace($sourceBody)) {
                        $promoteBody += "`r`n`r`n$sourceBody"
                    }

                    if ($promoteKind -eq "promote-daily-to-project") {
                        $classification = "project_note"
                        $titleStrategy = "project_name - topic"
                    }
                    else {
                        $classification = "knowledge_note"
                        $titleStrategy = "clear_topic_name"
                    }

                    $decisionPayload = [ordered]@{
                        status = "success"
                        decision = [ordered]@{
                            generated_at = (Get-Date -Format o)
                            decision_status = "confident"
                            classification = $classification
                            recommended_directory = $targetDirectory
                            recommended_title_strategy = $titleStrategy
                            reasoning_summary = "Promote decision created from a reviewed Daily candidate."
                            confidence = "high"
                            fallback_directory = "02 Daily"
                            candidate_directories = @($targetDirectory, "02 Daily")
                            applied_rules = @("phase_5_promote_review_gate")
                            missing_information = @()
                        }
                    }

                    $decisionJson = $decisionPayload | ConvertTo-Json -Depth 6 -Compress
                    $writeResult = & "$PSScriptRoot\invoke-life-os-controlled-write.ps1" -DecisionJson $decisionJson -Text $promoteBody -Mode Create -Title $resolvedTitle -ProjectName $resolvedProjectName -Path $resolvedPath -AsObject

                    if ($writeResult.status -eq "success") {
                        $result = New-Result -Status "success" -Outcome "success" -Reason "Created promoted note and preserved the source Daily note." -PromoteKind $promoteKind -SourceRelativePathValue $normalizedSourcePath -TargetRelativePathValue $writeResult.write_result.target_relative_path
                        $result.promote_result.review_status = $candidate.review_status
                        $result.promote_result.created_target = $true
                        $result.promote_result.source_link = "[[$sourceNoteStem]]"
                    }
                    elseif ($writeResult.status -eq "blocked") {
                        $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "controlled_write_blocked" -Reason $writeResult.write_result.reason -PromoteKind $promoteKind -SourceRelativePathValue $normalizedSourcePath
                        $result.promote_result.review_status = $candidate.review_status
                        if ($writeResult.write_result.failure_category) {
                            $result.promote_result.write_failure_category = $writeResult.write_result.failure_category
                        }
                    }
                    else {
                        $result = New-Result -Status "failed" -Outcome "failed" -FailureCategory "controlled_write_failed" -Reason $writeResult.write_result.reason -PromoteKind $promoteKind -SourceRelativePathValue $normalizedSourcePath
                        $result.promote_result.review_status = $candidate.review_status
                        if ($writeResult.write_result.failure_category) {
                            $result.promote_result.write_failure_category = $writeResult.write_result.failure_category
                        }
                    }
                }
            }
        }
    }
}
catch {
    $result = New-Result -Status "failed" -Outcome "failed" -FailureCategory "promote_execution_failed" -Reason $_.Exception.Message -SourceRelativePathValue $SourceRelativePath
}

if ($AsObject) {
    [pscustomobject]$result
    exit 0
}

$result | ConvertTo-Json -Depth 7
if ($result.status -eq "failed") {
    exit 1
}
