param(
    [string]$Text,

    [string]$ProjectName,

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

try {
    $taxonomyResult = & "$PSScriptRoot\get-life-os-taxonomy.ps1" -AsObject
    $policyResult = & "$PSScriptRoot\get-life-os-policy.ps1" -AsObject

    if ($taxonomyResult.status -ne "success" -or $policyResult.status -ne "success") {
        throw "Could not load taxonomy or policy."
    }

    if ([string]::IsNullOrWhiteSpace($Text)) {
        $result = [ordered]@{
            status = "success"
            decision = [ordered]@{
                generated_at = (Get-Date -Format o)
                decision_status = "needs_user_input"
                classification = "daily_capture"
                recommended_directory = ""
                recommended_title_strategy = ""
                reasoning_summary = "No capture text was provided."
                confidence = "low"
                fallback_directory = $taxonomyResult.taxonomy.default_fallback_directory
                candidate_directories = @()
                applied_rules = @("empty_input_requires_more_information")
                missing_information = @("capture_text")
            }
        }
    }
    else {
        $normalized = $Text.ToLowerInvariant()

        $dailyPatterns = @("today", "meeting", "log", "todo", "journal", "quick capture", "record", "note", "today's")
        $projectPatterns = @("project", "deliverable", "deployment", "bug", "api", "interface", "decision", "task", "milestone", "repo")
        $knowledgePatterns = @("method", "principle", "checklist", "lesson", "pattern", "guideline", "reusable", "workflow", "best practice")
        $resourcePatterns = @("http://", "https://", "documentation", "reference", "excerpt", "tutorial", "official docs", "raw material")

        $dailyScore = 1 + (Get-MatchCount -InputText $normalized -Patterns $dailyPatterns)
        $projectScore = (Get-MatchCount -InputText $normalized -Patterns $projectPatterns)
        $knowledgeScore = (Get-MatchCount -InputText $normalized -Patterns $knowledgePatterns)
        $resourceScore = (Get-MatchCount -InputText $normalized -Patterns $resourcePatterns)

        if (-not [string]::IsNullOrWhiteSpace($ProjectName)) {
            $projectScore += 2
        }

        $classification = "daily_capture"
        $decisionStatus = "confident"
        $recommendedDirectory = "02 Daily"
        $recommendedTitleStrategy = $policyResult.policy.title_rules."02 Daily"
        $reasoningSummary = "Defaulting to Daily because the content looks like same-day capture."
        $confidence = "medium"
        $candidateDirectories = @("02 Daily")
        $appliedRules = @("fallback_directory_is_02_Daily")
        $missingInformation = @()

        if ($resourceScore -gt 0 -and $resourceScore -ge $knowledgeScore -and $resourceScore -ge $projectScore) {
            $classification = "resource_note"
            $decisionStatus = "fallback"
            $recommendedDirectory = "02 Daily"
            $recommendedTitleStrategy = $policyResult.policy.title_rules."02 Daily"
            $reasoningSummary = "The content looks like external reference material, but Resources is outside the first-phase writable roots."
            $confidence = "low"
            $candidateDirectories = @("06 Resources", "02 Daily")
            $appliedRules = @("resource_notes_are_not_in_first_phase_writable_roots", "fallback_directory_is_02_Daily")
        }
        elseif ($projectScore -gt $knowledgeScore -and $projectScore -gt $dailyScore) {
            $classification = "project_note"
            $candidateDirectories = @("03 Projects", "02 Daily")

            if ([string]::IsNullOrWhiteSpace($ProjectName)) {
                $decisionStatus = "fallback"
                $recommendedDirectory = "02 Daily"
                $recommendedTitleStrategy = $policyResult.policy.title_rules."02 Daily"
                $reasoningSummary = "Project signals are present, but the project name is missing, so the result falls back to Daily."
                $confidence = "low"
                $appliedRules = @("unknown_project_name_falls_back_to_02_Daily")
                $missingInformation = @("project_name")
            }
            else {
                $decisionStatus = "confident"
                $recommendedDirectory = "03 Projects"
                $recommendedTitleStrategy = $policyResult.policy.title_rules."03 Projects"
                $reasoningSummary = "Project signals are strongest and a project name was provided."
                $confidence = "high"
                $appliedRules = @("prefer_projects_for_goal_or_deliverable_bound_content")
            }
        }
        elseif ($knowledgeScore -gt $projectScore -and $knowledgeScore -gt $dailyScore) {
            $classification = "knowledge_note"
            $candidateDirectories = @("05 Knowledge", "02 Daily")

            if ($knowledgeScore -ge 2) {
                $decisionStatus = "confident"
                $recommendedDirectory = "05 Knowledge"
                $recommendedTitleStrategy = $policyResult.policy.title_rules."05 Knowledge"
                $reasoningSummary = "Knowledge signals are stronger than daily or project signals, and the content looks reusable across projects."
                $confidence = "high"
                $appliedRules = @("prefer_knowledge_for_reusable_methods", "fallback_directory_is_02_Daily")
            }
            else {
                $decisionStatus = "fallback"
                $recommendedDirectory = "02 Daily"
                $recommendedTitleStrategy = $policyResult.policy.title_rules."02 Daily"
                $reasoningSummary = "Some knowledge signals are present, but they are too weak for a confident Knowledge note."
                $confidence = "low"
                $appliedRules = @("weak_knowledge_signal_falls_back_to_02_Daily")
            }
        }
        elseif ($projectScore -gt 0 -and $knowledgeScore -gt 0 -and [Math]::Abs($projectScore - $knowledgeScore) -le 1) {
            $classification = if (-not [string]::IsNullOrWhiteSpace($ProjectName)) { "project_note" } else { "daily_capture" }
            $decisionStatus = "fallback"
            $recommendedDirectory = "02 Daily"
            $recommendedTitleStrategy = $policyResult.policy.title_rules."02 Daily"
            $reasoningSummary = "The content mixes project context and reusable knowledge, so it falls back to Daily for safe capture."
            $confidence = "low"
            $candidateDirectories = if (-not [string]::IsNullOrWhiteSpace($ProjectName)) { @("03 Projects", "05 Knowledge", "02 Daily") } else { @("05 Knowledge", "02 Daily") }
            $appliedRules = @("mixed_content_prefers_safe_daily_fallback")
        }

        $result = [ordered]@{
            status = "success"
            decision = [ordered]@{
                generated_at = (Get-Date -Format o)
                decision_status = $decisionStatus
                classification = $classification
                recommended_directory = $recommendedDirectory
                recommended_title_strategy = $recommendedTitleStrategy
                reasoning_summary = $reasoningSummary
                confidence = $confidence
                fallback_directory = $taxonomyResult.taxonomy.default_fallback_directory
                candidate_directories = $candidateDirectories
                applied_rules = $appliedRules
                missing_information = $missingInformation
            }
        }
    }
}
catch {
    $result = New-ErrorResult -ErrorCode "decision_upstream_contract_failed" -Message $_.Exception.Message
}

if ($AsObject) {
    [pscustomobject]$result
    exit 0
}

$result | ConvertTo-Json -Depth 7
if ($result.status -eq "error") {
    exit 1
}
