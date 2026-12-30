Describe 'UnitTest-BuildPolicies' {

    BeforeAll {
        Import-Module -Name $PSScriptRoot\PolicyPesterTestHelper.psm1 -Force -Verbose

        New-Item -Name "buildout" -Type Directory
        
        # Build the PR policies, initiatives, and role definitions to a temp folder
        bicep build ./src/templates/policies.bicep --outfile ./buildout/policies.json
        bicep build ./src/templates/initiatives.bicep --outfile ./buildout/initiatives.json
        bicep build ./src/templates/roles.bicep --outfile ./buildout/customRoleDefinitions.json
    }

    Context "Check Policy Builds" {

        It "Check policies build done" {
            $prFile = "./eslzArm/managementGroupTemplates/policyDefinitions/policies.json"
            $buildFile = "./buildout/policies.json"

            $buildJson = Remove-JSONMetadata -TemplateObject (Get-Content $buildFile -Raw | ConvertFrom-Json -Depth 99 -AsHashtable)
            $buildJson = ConvertTo-OrderedHashtable -JSONInputObject (ConvertTo-Json $buildJson -Depth 99)

            $prJson = Remove-JSONMetadata -TemplateObject (Get-Content $prFile -Raw | ConvertFrom-Json -Depth 99 -AsHashtable)
            $prJson = ConvertTo-OrderedHashtable -JSONInputObject (ConvertTo-Json $prJson -Depth 99)

            # Compare files we built to the PR files
            (ConvertTo-Json $buildJson -Depth 99) | Should -Be (ConvertTo-Json $prJson -Depth 99) -Because "the [policies.json] should be based on the latest [policies.bicep] file. Please run [` bicep build ./src/templates/policies.bicep --outfile ./eslzArm/managementGroupTemplates/policyDefinitions/policies.json `] using the latest Bicep CLI version."
        }

        It "Check initiatives build done" {
            $PRfile = "./eslzArm/managementGroupTemplates/policyDefinitions/initiatives.json"
            $buildFile = "./buildout/initiatives.json"

            $buildJson = Remove-JSONMetadata -TemplateObject (Get-Content $buildFile -Raw | ConvertFrom-Json -Depth 99 -AsHashtable)
            $buildJson = ConvertTo-OrderedHashtable -JSONInputObject (ConvertTo-Json $buildJson -Depth 99)

            $prJson = Remove-JSONMetadata -TemplateObject (Get-Content $prFile -Raw | ConvertFrom-Json -Depth 99 -AsHashtable)
            $prJson = ConvertTo-OrderedHashtable -JSONInputObject (ConvertTo-Json $prJson -Depth 99)

            # Compare files we built to the PR files
            (ConvertTo-Json $buildJson -Depth 99) | Should -Be (ConvertTo-Json $prJson -Depth 99) -Because "the [initiatives.json] should be based on the latest [initiatives.bicep] file. Please run [` bicep build ./src/templates/initiatives.bicep --outfile ./eslzArm/managementGroupTemplates/policyDefinitions/initiatives.json `] using the latest Bicep CLI version."
        }

        It "Check role definitions build done" {
            $PRfile = "./eslzArm/managementGroupTemplates/roleDefinitions/customRoleDefinitions.json"
            $buildFile = "./buildout/customRoleDefinitions.json"

            $buildJson = Remove-JSONMetadata -TemplateObject (Get-Content $buildFile -Raw | ConvertFrom-Json -Depth 99 -AsHashtable)
            $buildJson = ConvertTo-OrderedHashtable -JSONInputObject (ConvertTo-Json $buildJson -Depth 99)

            $prJson = Remove-JSONMetadata -TemplateObject (Get-Content $prFile -Raw | ConvertFrom-Json -Depth 99 -AsHashtable)
            $prJson = ConvertTo-OrderedHashtable -JSONInputObject (ConvertTo-Json $prJson -Depth 99)

            # Compare files we built to the PR files
            (ConvertTo-Json $buildJson -Depth 99) | Should -Be (ConvertTo-Json $prJson -Depth 99) -Because "the [customRoleDefinitions.json] should be based on the latest [customRoleDefinitions.bicep] file. Please run [` bicep build ./src/templates/roles.bicep --outfile ./eslzArm/managementGroupTemplates/roleDefinitions/customRoleDefinitions.json `] using the latest Bicep CLI version."
        }
    }

    Context "Check generated policy set definition copies" {

        BeforeAll {
            $templateFolder = Join-Path $PSScriptRoot '../../src/templates'
            $copies = @(& (Join-Path $PSScriptRoot '../../src/scripts/Update-MinifiedPolicySetDefinitions.ps1') -Check)
        }

        It "Check generated copies match their sources" {
            $copies.Count | Should -BeGreaterThan 0 -Because "src/templates/generated should hold the copies that initiatives.bicep loads"
            $staleCopies = @($copies | Where-Object { -not $_.UpToDate } | ForEach-Object { $_.Copy })
            $staleCopies | Should -BeNullOrEmpty -Because "initiatives.bicep loads these copies instead of their sources. Please run [` ./src/scripts/Update-MinifiedPolicySetDefinitions.ps1 `] and then [` bicep build ./src/templates/initiatives.bicep --outfile ./eslzArm/managementGroupTemplates/policyDefinitions/initiatives.json `]"
        }

        It "Check files loaded by initiatives.bicep stay within the loadTextContent limit" {
            # loadTextContent accepts at most 131,072 characters (BCP184). Azure Resource Manager has the same limit for the string
            # that replace() returns when it swaps the scope placeholder for a management group ID of up to 90 characters, 83 more
            # than the placeholder, so that growth is counted too.
            $placeholder = '/providers/Microsoft.Management/managementGroups/contoso'
            $loadedFiles = @(Get-Content -Path (Join-Path $templateFolder 'initiatives.bicep') |
                Where-Object { $_ -notmatch '^\s*//' } |
                ForEach-Object { [regex]::Matches($_, "loadTextContent\('([^']+)'\)") } |
                ForEach-Object { $_.Groups[1].Value } |
                Sort-Object -Unique)
            $loadedFiles.Count | Should -BeGreaterThan 0
            $tooLarge = @(foreach ($file in $loadedFiles) {
                    $text = [System.IO.File]::ReadAllText((Join-Path $templateFolder $file))
                    $deployedLength = $text.Length + 83 * [regex]::Matches($text, [regex]::Escape($placeholder)).Count
                    if ($deployedLength -gt 131072) {
                        "$file ($($text.Length) characters, up to $deployedLength once the scope is replaced)"
                    }
                })
            $tooLarge | Should -BeNullOrEmpty -Because "a policy set definition close to the limit should be loaded from a copy without insignificant whitespace: run [` ./src/scripts/Update-MinifiedPolicySetDefinitions.ps1 -Name <file name without .json> `] and load generated/<file name>.min.json in initiatives.bicep"
        }
    }

    AfterAll {
        # These are not the droids you are looking for... 
    }
}