param(
    [string]$DecisionJsonPath,

    [string]$DecisionJson,

    [Parameter(Mandatory = $true)]
    [string]$Text,

    [ValidateSet("Auto", "Create", "Append")]
    [string]$Mode = "Auto",

    [string]$ProjectName,

    [string]$Topic,

    [string]$Title,

    [string]$TargetRelativePath,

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

        [string]$ModeValue,

        [string]$TitleValue,

        [string]$TitleRule,

        [string]$TargetRelativePathValue,

        [string]$TargetPathValue
    )

    $payload = [ordered]@{
        status = $Status
        write_result = [ordered]@{
            outcome = $Outcome
            reason = $Reason
        }
    }

    if (-not [string]::IsNullOrWhiteSpace($FailureCategory)) {
        $payload.write_result.failure_category = $FailureCategory
    }
    if (-not [string]::IsNullOrWhiteSpace($ModeValue)) {
        $payload.write_result.mode = $ModeValue.ToLowerInvariant()
    }
    if (-not [string]::IsNullOrWhiteSpace($TitleValue)) {
        $payload.write_result.title = $TitleValue
    }
    if (-not [string]::IsNullOrWhiteSpace($TitleRule)) {
        $payload.write_result.title_rule = $TitleRule
    }
    if (-not [string]::IsNullOrWhiteSpace($TargetRelativePathValue)) {
        $payload.write_result.target_relative_path = $TargetRelativePathValue.Replace("\", "/")
    }
    if (-not [string]::IsNullOrWhiteSpace($TargetPathValue)) {
        $payload.write_result.target_path = $TargetPathValue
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

function Get-DecisionObject {
    param(
        [string]$DecisionPath,
        [string]$DecisionText
    )

    if (-not [string]::IsNullOrWhiteSpace($DecisionPath)) {
        if (-not (Test-Path -LiteralPath $DecisionPath -PathType Leaf)) {
            throw "Decision file does not exist: $DecisionPath"
        }

        return (Get-Content -LiteralPath $DecisionPath -Raw -Encoding UTF8 | ConvertFrom-Json)
    }

    if (-not [string]::IsNullOrWhiteSpace($DecisionText)) {
        return ($DecisionText | ConvertFrom-Json)
    }

    throw "Decision JSON input is required."
}

function Normalize-RelativePath {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RelativePath
    )

    $normalized = $RelativePath.Replace("/", "\").TrimStart("\")
    if ([System.IO.Path]::IsPathRooted($normalized)) {
        throw "Target relative path must not be rooted."
    }
    if ($normalized -match '(^|\\)\.\.(\\|$)') {
        throw "Target relative path must not escape the vault root."
    }

    return $normalized
}

function Get-PathRootSegment {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RelativePath
    )

    return ($RelativePath.Replace("/", "\").Split("\") | Where-Object { $_ -ne "" } | Select-Object -First 1)
}

function Get-FileNameWithoutExtensionSafe {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RelativePath
    )

    return [System.IO.Path]::GetFileNameWithoutExtension($RelativePath.Replace("/", "\"))
}

function Test-BasicNoteStructure {
    param(
        [Parameter(Mandatory = $true)]
        [string]$NotePath
    )

    $content = Get-Content -LiteralPath $NotePath -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($content)) {
        return $true
    }

    $trimmed = $content.TrimStart()
    return ($trimmed.StartsWith("---") -or $trimmed.StartsWith("# "))
}

function Get-AutoTitle {
    param(
        [Parameter(Mandatory = $true)]
        [string]$TitleRule,

        [string]$ExplicitTitle,

        [string]$ProjectNameValue,

        [string]$TopicValue
    )

    if (-not [string]::IsNullOrWhiteSpace($ExplicitTitle)) {
        return $ExplicitTitle
    }

    switch ($TitleRule) {
        "YYYY-MM-DD" {
            return (Get-Date -Format "yyyy-MM-dd")
        }
        "project_name - topic" {
            if ([string]::IsNullOrWhiteSpace($ProjectNameValue) -or [string]::IsNullOrWhiteSpace($TopicValue)) {
                throw "Project title generation requires both ProjectName and Topic."
            }

            return "$ProjectNameValue - $TopicValue"
        }
        "clear_topic_name" {
            if ([string]::IsNullOrWhiteSpace($TopicValue)) {
                throw "Knowledge title generation requires Topic or Title."
            }

            return $TopicValue
        }
        default {
            throw "Unsupported title rule: $TitleRule"
        }
    }
}

function New-NoteContent {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RootDirectory,

        [Parameter(Mandatory = $true)]
        [string]$TitleValue,

        [Parameter(Mandatory = $true)]
        [string]$BodyText,

        [string]$ProjectNameValue
    )

    switch ($RootDirectory) {
        "02 Daily" {
            return @"
---
tags:
  - daily
date: $(Get-Date -Format "yyyy-MM-dd")
---

# $TitleValue

## Notes

$BodyText
"@
        }
        "03 Projects" {
            $frontmatter = @(
                "---",
                "tags:",
                "  - project",
                "status: active"
            )
            if (-not [string]::IsNullOrWhiteSpace($ProjectNameValue)) {
                $frontmatter += "aliases:"
                $frontmatter += "  - $ProjectNameValue"
            }
            $frontmatter += "---"

            return (($frontmatter -join "`r`n") + @"

# $TitleValue

## Goal

## Current Status

## Next Step

## Decisions And Notes

$BodyText
"@)
        }
        "05 Knowledge" {
            return @"
---
tags:
  - knowledge
---

# $TitleValue

## Core Conclusion

$BodyText

## Related Links
"@
        }
        default {
            throw "Unsupported root directory for content generation: $RootDirectory"
        }
    }
}

function New-AppendBlock {
    param(
        [Parameter(Mandatory = $true)]
        [string]$BodyText
    )

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    return @"

## Additional Notes $timestamp

$BodyText
"@
}

try {
    $resolvedPath = Resolve-VaultPath -RequestedPath $Path
    $taxonomyResult = & "$PSScriptRoot\get-life-os-taxonomy.ps1" -AsObject
    $policyResult = & "$PSScriptRoot\get-life-os-policy.ps1" -AsObject

    if ($taxonomyResult.status -ne "success" -or $policyResult.status -ne "success") {
        $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "decision_contract_failed" -Reason "Taxonomy or policy could not be loaded."
    }
    else {
        $decisionPayload = Get-DecisionObject -DecisionPath $DecisionJsonPath -DecisionText $DecisionJson
        if ($decisionPayload.status -ne "success") {
            $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "decision_contract_failed" -Reason "Decision payload is not successful."
        }
        else {
            $decision = $decisionPayload.decision
            if ($decision.decision_status -ne "confident") {
                $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "decision_not_write_ready" -Reason "Decision status $($decision.decision_status) cannot enter controlled write."
            }
            else {
                $recommendedDirectory = $decision.recommended_directory
                $titleRule = $decision.recommended_title_strategy

                if (-not [string]::IsNullOrWhiteSpace($TargetRelativePath)) {
                    $relativePath = Normalize-RelativePath -RelativePath $TargetRelativePath
                    $finalTitle = if (-not [string]::IsNullOrWhiteSpace($Title)) { $Title } else { Get-FileNameWithoutExtensionSafe -RelativePath $relativePath }
                }
                else {
                    $finalTitle = Get-AutoTitle -TitleRule $titleRule -ExplicitTitle $Title -ProjectNameValue $ProjectName -TopicValue $Topic
                    $relativePath = Normalize-RelativePath -RelativePath (Join-Path -Path $recommendedDirectory -ChildPath ($finalTitle + ".md"))
                }

                $rootSegment = Get-PathRootSegment -RelativePath $relativePath
                if ($taxonomyResult.taxonomy.writable_roots -notcontains $rootSegment) {
                    $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "path_security_failed" -Reason "Target root is not in writable_roots." -TitleValue $finalTitle -TitleRule $titleRule -TargetRelativePathValue $relativePath
                }
                else {
                    $segments = $relativePath.Replace("/", "\").Split("\") | Where-Object { $_ -ne "" }
                    if ($rootSegment -eq "03 Projects" -and $segments.Count -gt 2) {
                        $nestedDir = Join-Path -Path $resolvedPath -ChildPath (Join-Path -Path $segments[0] -ChildPath $segments[1])
                        if (-not (Test-Path -LiteralPath $nestedDir -PathType Container)) {
                            $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "missing_target_directory" -Reason "Project nested directory mode is not currently available for missing subdirectories." -TitleValue $finalTitle -TitleRule $titleRule -TargetRelativePathValue $relativePath
                        }
                    }
                }

                if (-not $result) {
                    $targetPath = Join-Path -Path $resolvedPath -ChildPath $relativePath
                    $resolvedVaultRoot = [IO.Path]::GetFullPath($resolvedPath)
                    $resolvedTargetPath = [IO.Path]::GetFullPath($targetPath)
                    if (-not $resolvedTargetPath.StartsWith($resolvedVaultRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
                        $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "path_security_failed" -Reason "Resolved target path escapes the vault root." -TitleValue $finalTitle -TitleRule $titleRule -TargetRelativePathValue $relativePath
                    }
                    else {
                        $targetDirectory = Split-Path -Path $targetPath -Parent
                        if (-not (Test-Path -LiteralPath $targetDirectory -PathType Container)) {
                            $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "missing_target_directory" -Reason "Target directory does not exist and auto-create is not enabled." -TitleValue $finalTitle -TitleRule $titleRule -TargetRelativePathValue $relativePath -TargetPathValue $targetPath
                        }
                    }
                }

                if (-not $result) {
                    $effectiveMode = $Mode
                    $targetExists = Test-Path -LiteralPath $targetPath -PathType Leaf
                    if ($Mode -eq "Auto") {
                        $effectiveMode = if ($targetExists) { "Append" } else { "Create" }
                    }

                    if ($effectiveMode -eq "Create" -and $targetExists) {
                        $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "target_file_state_unsafe" -Reason "Create mode cannot overwrite an existing file." -ModeValue $effectiveMode -TitleValue $finalTitle -TitleRule $titleRule -TargetRelativePathValue $relativePath -TargetPathValue $targetPath
                    }
                    elseif ($effectiveMode -eq "Append" -and -not $targetExists) {
                        $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "target_file_state_unsafe" -Reason "Append mode requires an existing file." -ModeValue $effectiveMode -TitleValue $finalTitle -TitleRule $titleRule -TargetRelativePathValue $relativePath -TargetPathValue $targetPath
                    }
                    elseif ($effectiveMode -eq "Append" -and -not (Test-BasicNoteStructure -NotePath $targetPath)) {
                        $result = New-Result -Status "blocked" -Outcome "blocked" -FailureCategory "target_file_state_unsafe" -Reason "Target file structure is not safe for append." -ModeValue $effectiveMode -TitleValue $finalTitle -TitleRule $titleRule -TargetRelativePathValue $relativePath -TargetPathValue $targetPath
                    }
                    else {
                        if ($effectiveMode -eq "Create") {
                            $content = New-NoteContent -RootDirectory $rootSegment -TitleValue $finalTitle -BodyText $Text -ProjectNameValue $ProjectName
                            Set-Content -LiteralPath $targetPath -Value $content -Encoding UTF8
                        }
                        else {
                            $appendBlock = New-AppendBlock -BodyText $Text
                            Add-Content -LiteralPath $targetPath -Value $appendBlock -Encoding UTF8
                        }

                        $result = New-Result -Status "success" -Outcome "success" -Reason "Path and decision passed validation checks." -ModeValue $effectiveMode -TitleValue $finalTitle -TitleRule $titleRule -TargetRelativePathValue $relativePath -TargetPathValue $targetPath
                    }
                }
            }
        }
    }
}
catch {
    $failureCategory = if ($_.Exception.Message -like "*requires both ProjectName and Topic*" -or $_.Exception.Message -like "*requires Topic or Title*") {
        "missing_required_title_input"
    }
    else {
        "filesystem_write_failed"
    }

    $result = New-Result -Status "failed" -Outcome "failed" -FailureCategory $failureCategory -Reason $_.Exception.Message -ModeValue $Mode -TitleValue $Title -TargetRelativePathValue $TargetRelativePath
}

if ($AsObject) {
    [pscustomobject]$result
    exit 0
}

$result | ConvertTo-Json -Depth 6
if ($result.status -eq "failed") {
    exit 1
}
