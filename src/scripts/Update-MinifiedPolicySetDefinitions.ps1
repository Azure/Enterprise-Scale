#Requires -Version 7.0

<#
.SYNOPSIS
    Writes copies without insignificant whitespace of the policy set definitions that src/templates/initiatives.bicep
    loads from src/templates/generated.

.DESCRIPTION
    Bicep's loadTextContent accepts at most 131,072 characters (error BCP184), and Azure Resource Manager has the same
    limit for strings in template language expressions, such as the replace() in initiatives.bicep. A policy set
    definition close to that limit keeps its indented source in src/resources/Microsoft.Authorization/policySetDefinitions,
    which the Azure Landing Zones Library and the tests read, and initiatives.bicep loads its copy from
    src/templates/generated instead.

    A copy is the same JSON value as its source: only spaces, tabs and line breaks outside JSON strings are removed.
    Every string, including the scope placeholder that initiatives.bicep replaces, is kept as written.

    Policy definitions are not supported: policies.bicep replaces '"location": "northeurope"', which contains a space
    that a copy would not have.

.PARAMETER Name
    File names, without .json, of the policy set definitions to copy. Defaults to the copies that already exist in
    src/templates/generated.

.PARAMETER Check
    Writes nothing. Returns every copy with UpToDate set to whether it matches its source.

.EXAMPLE
    ./src/scripts/Update-MinifiedPolicySetDefinitions.ps1

    Updates every copy after its source changed. Then rebuild initiatives.json:
    bicep build ./src/templates/initiatives.bicep --outfile ./eslzArm/managementGroupTemplates/policyDefinitions/initiatives.json

.EXAMPLE
    ./src/scripts/Update-MinifiedPolicySetDefinitions.ps1 -Name Deploy-Private-DNS-Zones

    Creates or updates the copy of Deploy-Private-DNS-Zones.json. To load a policy set definition from a new copy,
    change its loadTextContent path in initiatives.bicep to generated/<name>.min.json.
#>

[CmdletBinding()]
param (
    [Parameter()]
    [string[]]$Name,

    [Parameter()]
    [switch]$Check
)

$ErrorActionPreference = 'Stop'

$repositoryRoot = (Resolve-Path -Path (Join-Path -Path $PSScriptRoot -ChildPath '../..')).Path
$sourceFolder = Join-Path -Path $repositoryRoot -ChildPath 'src/resources/Microsoft.Authorization/policySetDefinitions'
$copyFolder = Join-Path -Path $repositoryRoot -ChildPath 'src/templates/generated'
$characterLimit = 131072
$scopePlaceholder = '/providers/Microsoft.Management/managementGroups/contoso'
# A management group ID has up to 90 characters, 83 more than 'contoso' in the placeholder.
$scopeGrowth = 83

function ConvertTo-MinifiedJson {
    param (
        [Parameter(Mandatory)]
        [string]$Json
    )

    $builder = [System.Text.StringBuilder]::new($Json.Length)
    $inString = $false
    $escaped = $false
    foreach ($character in $Json.ToCharArray()) {
        if ($inString) {
            $null = $builder.Append($character)
            if ($escaped) {
                $escaped = $false
            }
            elseif ($character -eq [char]'\') {
                $escaped = $true
            }
            elseif ($character -eq [char]'"') {
                $inString = $false
            }
        }
        elseif ($character -eq [char]'"') {
            $inString = $true
            $null = $builder.Append($character)
        }
        elseif ($character -notin @([char]' ', [char]"`t", [char]"`r", [char]"`n")) {
            $null = $builder.Append($character)
        }
    }
    $builder.ToString()
}

function Get-JsonValueText {
    param (
        [Parameter(Mandatory)]
        [string]$Json
    )

    $Json | ConvertFrom-Json -AsHashtable -Depth 100 | ConvertTo-Json -Depth 100 -Compress
}

if (-not $Name) {
    $Name = @(Get-ChildItem -Path $copyFolder -Filter '*.min.json' -File -ErrorAction SilentlyContinue |
            ForEach-Object -Process { $_.Name.Substring(0, $_.Name.Length - '.min.json'.Length) })
}

foreach ($requestedName in $Name) {
    $baseName = $requestedName -replace '\.json$', ''
    $sourcePath = Join-Path -Path $sourceFolder -ChildPath "$baseName.json"
    $copyPath = Join-Path -Path $copyFolder -ChildPath "$baseName.min.json"
    if (-not (Test-Path -Path $sourcePath -PathType Leaf)) {
        throw "Policy set definition not found: $sourcePath"
    }

    $source = [System.IO.File]::ReadAllText($sourcePath)
    $copy = ConvertTo-MinifiedJson -Json $source
    if ((Get-JsonValueText -Json $copy) -cne (Get-JsonValueText -Json $source)) {
        throw "The copy of $sourcePath is not the same JSON value as the source."
    }

    $currentCopy = $null
    if (Test-Path -Path $copyPath -PathType Leaf) {
        $currentCopy = [System.IO.File]::ReadAllText($copyPath)
    }
    $upToDate = $currentCopy -ceq $copy
    $written = $false
    if (-not $Check -and -not $upToDate) {
        $null = New-Item -Path $copyFolder -ItemType Directory -Force
        [System.IO.File]::WriteAllText($copyPath, $copy, [System.Text.UTF8Encoding]::new($false))
        $written = $true
        $upToDate = $true
    }

    $placeholderCount = [regex]::Matches($copy, [regex]::Escape($scopePlaceholder)).Count
    [pscustomobject]@{
        Name           = $baseName
        Source         = [System.IO.Path]::GetRelativePath($repositoryRoot, $sourcePath).Replace('\', '/')
        Copy           = [System.IO.Path]::GetRelativePath($repositoryRoot, $copyPath).Replace('\', '/')
        SourceLength   = $source.Length
        CopyLength     = $copy.Length
        DeployedLength = $copy.Length + $scopeGrowth * $placeholderCount
        Limit          = $characterLimit
        UpToDate       = $upToDate
        Written        = $written
    }
}
