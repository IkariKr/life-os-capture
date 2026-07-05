param(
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

    $readmePath = Join-Path -Path $resolvedPath -ChildPath "README.md"
    $agentsPath = Join-Path -Path $resolvedPath -ChildPath "AGENTS.md"

    if (-not (Test-Path -LiteralPath $readmePath -PathType Leaf) -or -not (Test-Path -LiteralPath $agentsPath -PathType Leaf)) {
        throw "README.md or AGENTS.md is missing from the target vault."
    }

    $null = Get-Content -LiteralPath $readmePath -Raw -Encoding UTF8
    $null = Get-Content -LiteralPath $agentsPath -Raw -Encoding UTF8

    $result = [ordered]@{
        status = "success"
        policy = [ordered]@{
            generated_at = (Get-Date -Format o)
            rule_sources = @(
                [ordered]@{
                    name = "README.md"
                    priority = 1
                    scope = @("structure", "naming", "templates", "frontmatter", "linking")
                },
                [ordered]@{
                    name = "AGENTS.md"
                    priority = 2
                    scope = @("agent_behavior", "directory_bias", "modification_boundaries")
                },
                [ordered]@{
                    name = "GLOSSARY.md"
                    priority = 3
                    scope = @("terminology_only")
                }
            )
            title_rules = [ordered]@{
                "02 Daily" = "YYYY-MM-DD"
                "03 Projects" = "project_name - topic"
                "05 Knowledge" = "clear_topic_name"
            }
            frontmatter_rules = [ordered]@{
                core_allowed_fields = @("title", "tags", "aliases", "status", "source", "date")
                note_type_defaults = [ordered]@{
                    "02 Daily" = [ordered]@{
                        recommended_fields = @("tags", "date")
                        recommended_tags = @("daily")
                    }
                    "03 Projects" = [ordered]@{
                        recommended_fields = @("tags", "status", "aliases")
                        recommended_tags = @("project")
                    }
                    "05 Knowledge" = [ordered]@{
                        recommended_fields = @("tags", "aliases")
                        recommended_tags = @("knowledge")
                    }
                }
            }
            linking_rules = [ordered]@{
                prefer_wikilinks = $true
                external_links_format = "standard_markdown_links"
                minimum_linking_expectations = @(
                    "Daily should link to related projects when mentioned",
                    "Project notes should link to relevant knowledge when mentioned",
                    "Knowledge notes should retain at least one source or related note link when available"
                )
            }
            template_rules = [ordered]@{
                "02 Daily" = [ordered]@{
                    minimum_sections = @("today_focus", "notes", "todo", "generated_links")
                }
                "03 Projects" = [ordered]@{
                    minimum_sections = @("goal", "current_status", "next_step", "related_material", "decisions_and_notes")
                }
                "05 Knowledge" = [ordered]@{
                    minimum_sections = @("core_conclusion", "explanation", "examples_or_use_cases", "related_links")
                }
            }
            default_fallbacks = [ordered]@{
                uncertain_destination = "02 Daily"
                unknown_project_name = "fallback_to_02_Daily"
                missing_03_projects_directory = "block_project_writes"
                conflicting_rules = "block_writes_until_resolved"
            }
            forbidden_actions = @(
                "write_to_vault_root",
                "invent_new_directory_system",
                "delete_user_content_without_request",
                "batch_move_or_rename_notes_without_user_confirmation",
                "add_unapproved_global_frontmatter_fields"
            )
        }
    }
}
catch {
    $errorCode = if ($_.Exception.Message -like "*README.md or AGENTS.md is missing*") {
        "policy_rule_source_missing"
    }
    elseif ($_.Exception.Message -like "*Could not resolve a valid Life OS vault path*") {
        "policy_path_resolution_failed"
    }
    else {
        "policy_rule_source_unreadable"
    }

    $result = New-ErrorResult -ErrorCode $errorCode -Message $_.Exception.Message
}

if ($AsObject) {
    [pscustomobject]$result
    exit 0
}

$result | ConvertTo-Json -Depth 8
if ($result.status -eq "error") {
    exit 1
}
