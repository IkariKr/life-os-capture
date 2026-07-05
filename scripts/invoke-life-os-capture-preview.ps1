param(
    [Parameter(Mandatory = $true)]
    [AllowEmptyString()]
    [string]$Text,

    [string]$ProjectName,

    [string]$Topic,

    [string]$Title,

    [switch]$DualArtifact,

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
        status = "failed"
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

function Get-PredictedTitle {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Directory,

        [string]$ProjectNameValue,

        [string]$TopicValue,

        [string]$ExplicitTitle
    )

    if (-not [string]::IsNullOrWhiteSpace($ExplicitTitle)) {
        return $ExplicitTitle
    }

    switch ($Directory) {
        "02 Daily" { return (Get-Date -Format "yyyy-MM-dd") }
        "03 Projects" {
            if (-not [string]::IsNullOrWhiteSpace($ProjectNameValue) -and -not [string]::IsNullOrWhiteSpace($TopicValue)) {
                return "$ProjectNameValue - $TopicValue"
            }
            if (-not [string]::IsNullOrWhiteSpace($ProjectNameValue)) {
                return "$ProjectNameValue - Context Note"
            }
            return ""
        }
        "05 Knowledge" {
            if (-not [string]::IsNullOrWhiteSpace($TopicValue)) {
                return $TopicValue
            }
            return ""
        }
        default { return "" }
    }
}

function Test-KnowledgeSignal {
    param([string]$InputText)

    $patterns = @("method", "principle", "checklist", "lesson", "pattern", "workflow", "reusable")
    foreach ($pattern in $patterns) {
        if ($InputText -match $pattern) {
            return $true
        }
    }

    return $false
}

function Test-ProjectSignal {
    param([string]$InputText)

    $patterns = @("project", "deliverable", "bug", "deployment", "decision", "release", "api")
    foreach ($pattern in $patterns) {
        if ($InputText -match $pattern) {
            return $true
        }
    }

    return $false
}

try {
    $resolvedPath = Resolve-VaultPath -RequestedPath $Path
    $decisionResult = & "$PSScriptRoot\get-life-os-destination-decision.ps1" -Text $Text -ProjectName $ProjectName -AsObject
    $taxonomyResult = & "$PSScriptRoot\get-life-os-taxonomy.ps1" -AsObject

    if ($decisionResult.status -ne "success" -or $taxonomyResult.status -ne "success") {
        throw "Could not load decision or upstream contracts."
    }

    $decision = $decisionResult.decision
    $primaryDirectory = $decision.recommended_directory
    $primaryTitle = ""
    $primaryMode = ""
    $primaryPath = ""
    if (-not [string]::IsNullOrWhiteSpace($primaryDirectory)) {
        $primaryTitle = Get-PredictedTitle -Directory $primaryDirectory -ProjectNameValue $ProjectName -TopicValue $Topic -ExplicitTitle $Title
        $primaryMode = if (-not [string]::IsNullOrWhiteSpace($primaryTitle) -and (Test-Path -LiteralPath (Join-Path -Path $resolvedPath -ChildPath (Join-Path -Path $primaryDirectory -ChildPath ($primaryTitle + ".md"))) -PathType Leaf)) { "append" } else { "create" }
        if (-not [string]::IsNullOrWhiteSpace($primaryTitle)) {
            $primaryPath = Join-Path -Path $resolvedPath -ChildPath (Join-Path -Path $primaryDirectory -ChildPath ($primaryTitle + ".md"))
        }
    }

    $previewStatus = switch ($decision.decision_status) {
        "confident" { "write_ready" }
        "fallback" { "fallback_only" }
        default { "needs_user_input" }
    }

    $primary = [ordered]@{
        classification = $decision.classification
        recommended_directory = $primaryDirectory
        predicted_write_mode = $primaryMode
        predicted_target_path = $primaryPath
        recommended_title = $primaryTitle
        fallback_directory = $decision.fallback_directory
    }

    $secondary = $null
    $normalized = $Text.ToLowerInvariant()
    if ($DualArtifact -and $decision.decision_status -eq "confident" -and (Test-ProjectSignal -InputText $normalized) -and (Test-KnowledgeSignal -InputText $normalized)) {
        if ($decision.classification -eq "project_note") {
            $secondaryTitle = if (-not [string]::IsNullOrWhiteSpace($Topic)) { "$Topic - Lessons" } else { "Reusable Lessons" }
            $secondary = [ordered]@{
                classification = "knowledge_note"
                recommended_directory = "05 Knowledge"
                predicted_write_mode = "create"
                predicted_target_path = (Join-Path -Path $resolvedPath -ChildPath (Join-Path -Path "05 Knowledge" -ChildPath ($secondaryTitle + ".md")))
                recommended_title = $secondaryTitle
            }
        }
        elseif ($decision.classification -eq "knowledge_note" -and -not [string]::IsNullOrWhiteSpace($ProjectName)) {
            $secondaryTitle = "$ProjectName - Context Note"
            $secondary = [ordered]@{
                classification = "project_note"
                recommended_directory = "03 Projects"
                predicted_write_mode = "create"
                predicted_target_path = (Join-Path -Path $resolvedPath -ChildPath (Join-Path -Path "03 Projects" -ChildPath ($secondaryTitle + ".md")))
                recommended_title = $secondaryTitle
            }
        }
    }

    $sourceTrace = [ordered]@{
        frontmatter_fields = @("date")
        body_fields = @("source_context")
        omitted_fields = @("vault_path")
    }

    $suggestedLinks = @()
    if (-not [string]::IsNullOrWhiteSpace($ProjectName)) {
        $suggestedLinks += "[[$ProjectName]]"
    }
    if (-not [string]::IsNullOrWhiteSpace($primaryTitle)) {
        $suggestedLinks += "[[$primaryTitle]]"
    }
    if ($null -ne $secondary -and -not [string]::IsNullOrWhiteSpace($secondary.recommended_title)) {
        $suggestedLinks += "[[$($secondary.recommended_title)]]"
    }

    $result = [ordered]@{
        status = "success"
        preview = [ordered]@{
            preview_status = $previewStatus
            primary = $primary
            secondary = $secondary
            source_trace = $sourceTrace
            link_plan = [ordered]@{
                suggested_links = @($suggestedLinks | Select-Object -Unique)
            }
        }
    }
}
catch {
    $result = New-ErrorResult -ErrorCode "preview_contract_failed" -Message $_.Exception.Message
}

if ($AsObject) {
    [pscustomobject]$result
    exit 0
}

$result | ConvertTo-Json -Depth 7
if ($result.status -eq "failed") {
    exit 1
}
