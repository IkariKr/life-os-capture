param(
    [string]$SourceRelativePath,

    [ValidateRange(1, 365)]
    [int]$Days = 14,

    [ValidateRange(1, 200)]
    [int]$Limit = 20,

    [string]$Path,

    [switch]$AsObject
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

function Get-RelativePathFromVault {
    param(
        [Parameter(Mandatory = $true)]
        [string]$VaultPath,

        [Parameter(Mandatory = $true)]
        [string]$NotePath
    )

    $resolvedVaultRoot = [System.IO.Path]::GetFullPath($VaultPath)
    $resolvedNotePath = [System.IO.Path]::GetFullPath($NotePath)
    if (-not $resolvedNotePath.StartsWith($resolvedVaultRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Note path is outside the vault root."
    }

    return $resolvedNotePath.Substring($resolvedVaultRoot.Length).TrimStart("\").Replace("\", "/")
}

function Remove-Frontmatter {
    param([string]$Content)

    if ($Content -match '^(?s)---\r?\n.*?\r?\n---\r?\n?') {
        return $Content.Substring($Matches[0].Length)
    }

    return $Content
}

function Get-HeadingValue {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Content,

        [Parameter(Mandatory = $true)]
        [string]$Prefix
    )

    foreach ($line in ($Content -split "\r?\n")) {
        if ($line.StartsWith($Prefix)) {
            return $line.Substring($Prefix.Length).Trim()
        }
    }

    return ""
}

function Get-FirstNonEmptyLine {
    param([string]$Content)

    foreach ($line in ($Content -split "\r?\n")) {
        if (-not [string]::IsNullOrWhiteSpace($line)) {
            return $line.Trim()
        }
    }

    return ""
}

function Test-DateLikeName {
    param([string]$Name)

    return ($Name -match '^\d{4}-\d{2}-\d{2}$')
}

function Get-WikiLinks {
    param([string]$Content)

    $links = @()
    $matches = [regex]::Matches($Content, '\[\[([^\]|#]+)(?:#[^\]|]+)?(?:\|[^\]]+)?\]\]')
    foreach ($match in $matches) {
        $links += $match.Groups[1].Value.Trim()
    }

    return @($links | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique)
}

function Get-MatchCount {
    param(
        [Parameter(Mandatory = $true)]
        [string]$InputText,

        [Parameter(Mandatory = $true)]
        [string[]]$Patterns
    )

    $count = 0
    foreach ($pattern in $Patterns) {
        if ($InputText -match $pattern) {
            $count++
        }
    }

    return $count
}

function New-TokenFromCodePoints {
    param(
        [Parameter(Mandatory = $true)]
        [int[]]$CodePoints
    )

    return (-join ($CodePoints | ForEach-Object { [char]$_ }))
}

function Get-SuggestedTopic {
    param(
        [string]$FileStem,
        [string]$Heading1,
        [string]$Heading2
    )

    if (-not [string]::IsNullOrWhiteSpace($Heading2)) {
        return $Heading2
    }
    if (-not [string]::IsNullOrWhiteSpace($Heading1) -and -not (Test-DateLikeName -Name $Heading1)) {
        return $Heading1
    }
    if (-not [string]::IsNullOrWhiteSpace($FileStem) -and -not (Test-DateLikeName -Name $FileStem)) {
        return $FileStem
    }

    return ""
}

function New-ReviewCandidate {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RelativePath,

        [Parameter(Mandatory = $true)]
        [string]$FullPath,

        [Parameter(Mandatory = $true)]
        [hashtable]$Indexes
    )

    $rawContent = Get-Content -LiteralPath $FullPath -Raw -Encoding UTF8
    $contentWithoutFrontmatter = Remove-Frontmatter -Content $rawContent
    $heading1 = Get-HeadingValue -Content $contentWithoutFrontmatter -Prefix "# "
    $heading2 = Get-HeadingValue -Content $contentWithoutFrontmatter -Prefix "## "
    $fileStem = [System.IO.Path]::GetFileNameWithoutExtension($FullPath)
    $noteTitle = if (-not [string]::IsNullOrWhiteSpace($heading1)) { $heading1 } else { $fileStem }
    $suggestedTopic = Get-SuggestedTopic -FileStem $fileStem -Heading1 $heading1 -Heading2 $heading2
    $wikiLinks = Get-WikiLinks -Content $rawContent
    $projectLinks = @($wikiLinks | Where-Object { $Indexes.ProjectNames.Contains($_) })
    $knowledgeLinks = @($wikiLinks | Where-Object { $Indexes.KnowledgeNames.Contains($_) })

    $normalized = $contentWithoutFrontmatter.ToLowerInvariant()
    $projectPatterns = @(
        "project", "deliverable", "release", "deployment", "decision", "bug", "milestone", "next step",
        (New-TokenFromCodePoints -CodePoints @(0x9879, 0x76EE)),
        (New-TokenFromCodePoints -CodePoints @(0x4EA4, 0x4ED8)),
        (New-TokenFromCodePoints -CodePoints @(0x7248, 0x672C)),
        (New-TokenFromCodePoints -CodePoints @(0x53D1, 0x5E03)),
        (New-TokenFromCodePoints -CodePoints @(0x51B3, 0x7B56)),
        (New-TokenFromCodePoints -CodePoints @(0x6392, 0x9519)),
        (New-TokenFromCodePoints -CodePoints @(0x5F53, 0x524D, 0x72B6, 0x6001)),
        (New-TokenFromCodePoints -CodePoints @(0x4E0B, 0x4E00, 0x6B65))
    )
    $knowledgePatterns = @(
        "method", "principle", "checklist", "lesson", "workflow", "reusable", "pattern", "guide",
        (New-TokenFromCodePoints -CodePoints @(0x65B9, 0x6CD5)),
        (New-TokenFromCodePoints -CodePoints @(0x539F, 0x5219)),
        (New-TokenFromCodePoints -CodePoints @(0x6E05, 0x5355)),
        (New-TokenFromCodePoints -CodePoints @(0x7ECF, 0x9A8C)),
        (New-TokenFromCodePoints -CodePoints @(0x6D41, 0x7A0B)),
        (New-TokenFromCodePoints -CodePoints @(0x590D, 0x7528)),
        (New-TokenFromCodePoints -CodePoints @(0x901A, 0x7528)),
        (New-TokenFromCodePoints -CodePoints @(0x6838, 0x5FC3, 0x7ED3, 0x8BBA)),
        (New-TokenFromCodePoints -CodePoints @(0x53EF, 0x590D, 0x7528))
    )

    $projectScore = Get-MatchCount -InputText $normalized -Patterns $projectPatterns
    $knowledgeScore = Get-MatchCount -InputText $normalized -Patterns $knowledgePatterns

    $projectHeadings = @(
        "Current Status",
        "Next Step",
        (New-TokenFromCodePoints -CodePoints @(0x76EE, 0x6807)),
        (New-TokenFromCodePoints -CodePoints @(0x5F53, 0x524D, 0x72B6, 0x6001)),
        (New-TokenFromCodePoints -CodePoints @(0x4E0B, 0x4E00, 0x6B65))
    )
    $knowledgeHeadings = @(
        "Core Conclusion",
        "Related Links",
        (New-TokenFromCodePoints -CodePoints @(0x6838, 0x5FC3, 0x7ED3, 0x8BBA)),
        (New-TokenFromCodePoints -CodePoints @(0x53EF, 0x590D, 0x7528, 0x65B9, 0x6CD5)),
        (New-TokenFromCodePoints -CodePoints @(0x53EF, 0x590D, 0x7528, 0x6D41, 0x7A0B))
    )

    if ($projectHeadings -contains $heading2) {
        $projectScore += 2
    }
    if ($knowledgeHeadings -contains $heading2) {
        $knowledgeScore += 2
    }

    $projectScore += $projectLinks.Count * 2
    $knowledgeScore += $knowledgeLinks.Count

    $reviewStatus = "keep_in_daily"
    $recommendedPromoteKind = ""
    $recommendedTargetDirectory = ""
    $relatedProjectNote = ""
    $rationaleSummary = "The note still looks like daily capture and does not yet need promotion."
    $canPromoteDirectly = $false
    $missingLinks = @()
    $missingInformation = @()

    if ($projectScore -gt 0 -and $knowledgeScore -gt 0 -and [Math]::Abs($projectScore - $knowledgeScore) -le 1) {
        $reviewStatus = "needs_manual_review"
        $rationaleSummary = "Both project and reusable knowledge signals are present, so this note needs manual review before promotion."
    }
    elseif ($knowledgeScore -ge 3 -and $knowledgeScore -gt $projectScore) {
        $reviewStatus = "promote_to_knowledge"
        $recommendedPromoteKind = "promote-daily-to-knowledge"
        $recommendedTargetDirectory = "05 Knowledge"
        $rationaleSummary = "Reusable method or lesson signals are strong enough for a standalone Knowledge note."
        $canPromoteDirectly = -not [string]::IsNullOrWhiteSpace($suggestedTopic)
        if (-not $canPromoteDirectly) {
            $missingInformation += "target_title"
        }
    }
    elseif ($projectScore -ge 3 -and $projectScore -gt $knowledgeScore) {
        if ($projectLinks.Count -gt 0) {
            $reviewStatus = "promote_to_project"
            $recommendedPromoteKind = "promote-daily-to-project"
            $recommendedTargetDirectory = "03 Projects"
            $relatedProjectNote = $projectLinks[0]
            $rationaleSummary = "Project-specific execution signals are strong and the note already references a project note."
            $canPromoteDirectly = -not [string]::IsNullOrWhiteSpace($suggestedTopic)
            if (-not $canPromoteDirectly) {
                $missingInformation += "target_title"
            }
        }
        else {
            $reviewStatus = "needs_manual_review"
            $recommendedPromoteKind = "promote-daily-to-project"
            $recommendedTargetDirectory = "03 Projects"
            $missingLinks += "project_note_link"
            $missingInformation += "project_name"
            $rationaleSummary = "Project signals are present, but a stable project target is missing."
        }
    }
    elseif (($knowledgeScore -gt 0 -or $projectScore -gt 0) -and [string]::IsNullOrWhiteSpace($suggestedTopic)) {
        $reviewStatus = "needs_manual_review"
        $rationaleSummary = "Some promotion signals exist, but the target title is not stable enough yet."
        $missingInformation += "target_title"
    }

    return [ordered]@{
        source_relative_path = $RelativePath
        source_title = $noteTitle
        source_last_write_time = (Get-Item -LiteralPath $FullPath).LastWriteTime.ToString("o")
        review_status = $reviewStatus
        recommended_promote_kind = $recommendedPromoteKind
        recommended_target_directory = $recommendedTargetDirectory
        suggested_title = $suggestedTopic
        related_project_note = $relatedProjectNote
        missing_links = @($missingLinks | Select-Object -Unique)
        missing_information = @($missingInformation | Select-Object -Unique)
        can_promote_directly = $canPromoteDirectly
        rationale_summary = $rationaleSummary
    }
}

try {
    $resolvedPath = Resolve-VaultPath -RequestedPath $Path
    $dailyRoot = Join-Path -Path $resolvedPath -ChildPath "02 Daily"
    if (-not (Test-Path -LiteralPath $dailyRoot -PathType Container)) {
        throw "Daily root does not exist in the vault."
    }

    $projectNames = @(
        Get-ChildItem -LiteralPath (Join-Path -Path $resolvedPath -ChildPath "03 Projects") -File -Filter *.md -ErrorAction Stop |
            ForEach-Object { $_.BaseName }
    )
    $knowledgeNames = @(
        Get-ChildItem -LiteralPath (Join-Path -Path $resolvedPath -ChildPath "05 Knowledge") -File -Filter *.md -ErrorAction Stop |
            ForEach-Object { $_.BaseName }
    )
    $indexes = @{
        ProjectNames = [System.Collections.Generic.HashSet[string]]::new([string[]]$projectNames, [System.StringComparer]::OrdinalIgnoreCase)
        KnowledgeNames = [System.Collections.Generic.HashSet[string]]::new([string[]]$knowledgeNames, [System.StringComparer]::OrdinalIgnoreCase)
    }

    $noteFiles = @()
    if (-not [string]::IsNullOrWhiteSpace($SourceRelativePath)) {
        $normalizedRelativePath = Normalize-RelativePath -RelativePath $SourceRelativePath
        if (-not $normalizedRelativePath.StartsWith("02 Daily\", [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Phase 5 review only supports notes under 02 Daily."
        }

        $fullPath = Join-Path -Path $resolvedPath -ChildPath $normalizedRelativePath
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) {
            throw "Source note does not exist: $normalizedRelativePath"
        }

        $noteFiles = @(Get-Item -LiteralPath $fullPath)
    }
    else {
        $cutoff = (Get-Date).AddDays(-1 * $Days)
        $noteFiles = @(
            Get-ChildItem -LiteralPath $dailyRoot -Recurse -File -Filter *.md |
                Where-Object { Test-DateLikeName -Name $_.BaseName } |
                Where-Object { $_.LastWriteTime -ge $cutoff } |
                Sort-Object LastWriteTime -Descending |
                Select-Object -First $Limit
        )
    }

    $candidates = @()
    foreach ($note in $noteFiles) {
        $relativePath = Get-RelativePathFromVault -VaultPath $resolvedPath -NotePath $note.FullName
        $candidates += [pscustomobject](New-ReviewCandidate -RelativePath $relativePath -FullPath $note.FullName -Indexes $indexes)
    }

    $result = [ordered]@{
        status = "success"
        review = [ordered]@{
            generated_at = (Get-Date -Format o)
            review_scope = [ordered]@{
                source_relative_path = if (-not [string]::IsNullOrWhiteSpace($SourceRelativePath)) { $SourceRelativePath.Replace("\", "/") } else { "" }
                days = $Days
                limit = $Limit
                daily_root = "02 Daily"
            }
            candidates = @($candidates)
        }
    }
}
catch {
    $result = New-ErrorResult -ErrorCode "review_candidates_failed" -Message $_.Exception.Message
}

if ($AsObject) {
    [pscustomobject]$result
    exit 0
}

$result | ConvertTo-Json -Depth 7
if ($result.status -eq "error") {
    exit 1
}
