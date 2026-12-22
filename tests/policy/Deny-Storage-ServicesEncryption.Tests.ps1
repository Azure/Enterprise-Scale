BeforeAll {
    function Invoke-AzCli {
        param([string[]]$Arguments)

        $output = @(& az @Arguments 2>&1 | ForEach-Object { "$_" })
        [pscustomobject]@{
            ExitCode = $LASTEXITCODE
            Output   = $output -join "`n"
        }
    }

    function Assert-AzCli {
        param([string[]]$Arguments)

        $result = Invoke-AzCli -Arguments $Arguments
        if ($result.ExitCode -ne 0) {
            throw "Azure CLI command failed: $($result.Output)"
        }
        return $result.Output
    }

    function New-TestStorageAccount {
        param(
            [Parameter(Mandatory)]
            [string]$Name,
            [string]$QueueKeyType,
            [string]$TableKeyType
        )

        $body = @{
            location = $script:Region
            kind     = 'StorageV2'
            sku      = @{ name = 'Standard_LRS' }
            tags     = @{ 'alz-issue' = '228' }
            properties = @{
                minimumTlsVersion = 'TLS1_2'
                supportsHttpsTrafficOnly = $true
                encryption = @{
                    keySource = 'Microsoft.Storage'
                    services  = @{}
                }
            }
        }
        if ($QueueKeyType) {
            $body.properties.encryption.services.queue = @{ enabled = $true; keyType = $QueueKeyType }
        }
        if ($TableKeyType) {
            $body.properties.encryption.services.table = @{ enabled = $true; keyType = $TableKeyType }
        }
        $bodyPath = Join-Path $script:BodyDirectory "$Name.json"
        $body | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $bodyPath -Encoding utf8

        $uri = "https://management.azure.com$($script:ResourceGroupScope)/providers/Microsoft.Storage/storageAccounts/${Name}?api-version=2023-05-01"
        Invoke-AzCli -Arguments @(
            'rest', '--method', 'put', '--url', $uri, '--body', "@$bodyPath",
            '--subscription', $script:SubscriptionId, '--output', 'json', '--only-show-errors'
        )
    }
}

Describe "Deny-Storage-ServicesEncryption" {
    BeforeAll {
        $script:CanCleanUp = $false
        $script:SubscriptionId = $env:SUBSCRIPTION_ID
        $script:TenantId = $env:TENANT_ID
        $script:Region = if ($env:ALZ_TEST_REGION) { $env:ALZ_TEST_REGION } else { 'uksouth' }
        $script:RunId = if ($env:ALZ_TEST_RUN_ID) {
            $env:ALZ_TEST_RUN_ID
        } else {
            [guid]::NewGuid().ToString('N').Substring(0, 12)
        }

        if ($script:SubscriptionId -notmatch '^[0-9a-fA-F-]{36}$' -or
            $script:TenantId -notmatch '^[0-9a-fA-F-]{36}$' -or
            $script:RunId -notmatch '^[0-9a-f]{12}$') {
            throw 'Set valid SUBSCRIPTION_ID and TENANT_ID values and a 12-character ALZ_TEST_RUN_ID.'
        }

        $tenant = Assert-AzCli -Arguments @(
            'account', 'show', '--subscription', $script:SubscriptionId,
            '--query', 'tenantId', '--output', 'tsv'
        )
        if ($tenant.Trim() -ne $script:TenantId) {
            throw 'The Azure CLI tenant does not match TENANT_ID.'
        }

        $script:ResourceGroupName = "t228-policy-$($script:RunId)"
        $script:ResourceGroupScope = "/subscriptions/$($script:SubscriptionId)/resourceGroups/$($script:ResourceGroupName)"
        $script:PolicyDefinitionName = "t228-storage-$($script:RunId)"
        $script:PolicyDefinitionId = "/subscriptions/$($script:SubscriptionId)/providers/Microsoft.Authorization/policyDefinitions/$($script:PolicyDefinitionName)"
        $script:AssignmentName = "t228-storage-$($script:RunId)-assignment"
        $script:BodyDirectory = Join-Path $TestDrive 'requests'
        New-Item -ItemType Directory -Force -Path $script:BodyDirectory | Out-Null

        $groupExists = Assert-AzCli -Arguments @(
            'group', 'exists', '--name', $script:ResourceGroupName,
            '--subscription', $script:SubscriptionId, '--output', 'tsv'
        )
        $definitionExists = Assert-AzCli -Arguments @(
            'policy', 'definition', 'list', '--subscription', $script:SubscriptionId,
            '--query', "[?name=='$($script:PolicyDefinitionName)'].name", '--output', 'tsv'
        )
        if ($groupExists.Trim() -eq 'true' -or $definitionExists.Trim()) {
            throw 'The issue-specific test resource group or policy definition already exists.'
        }

        $sourcePath = Join-Path $PSScriptRoot '../../src/resources/Microsoft.Authorization/policyDefinitions/Deny-Storage-ServicesEncryption.json'
        $source = Get-Content -LiteralPath $sourcePath -Raw | ConvertFrom-Json
        $rulePath = Join-Path $script:BodyDirectory 'policy-rule.json'
        $parametersPath = Join-Path $script:BodyDirectory 'policy-parameters.json'
        $metadataPath = Join-Path $script:BodyDirectory 'policy-metadata.json'
        $assignmentParametersPath = Join-Path $script:BodyDirectory 'assignment-parameters.json'
        $assignmentMetadataPath = Join-Path $script:BodyDirectory 'assignment-metadata.json'
        $ruleJson = ConvertTo-Json -InputObject $source.properties.policyRule -Depth 40 -Compress
        $ruleJson = $ruleJson.Replace('[[parameters(', '[parameters(')
        $ruleJson | Set-Content -LiteralPath $rulePath -Encoding utf8
        $source.properties.parameters | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $parametersPath -Encoding utf8
        $metadata = $source.properties.metadata
        $metadata | Add-Member -NotePropertyName 'alz-issue' -NotePropertyValue '228'
        $metadata | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $metadataPath -Encoding utf8
        @{ effect = @{ value = 'Deny' } } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $assignmentParametersPath -Encoding utf8
        @{ 'alz-issue' = '228' } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $assignmentMetadataPath -Encoding utf8

        $script:CanCleanUp = $true
        $null = Assert-AzCli -Arguments @(
            'group', 'create', '--name', $script:ResourceGroupName,
            '--location', $script:Region, '--tags', 'alz-issue=228',
            '--subscription', $script:SubscriptionId, '--output', 'none'
        )
        $null = Assert-AzCli -Arguments @(
            'policy', 'definition', 'create', '--name', $script:PolicyDefinitionName,
            '--display-name', 'Temporary ALZ issue 228 storage encryption repro',
            '--description', 'Temporary issue 228 policy regression test.',
            '--mode', $source.properties.mode, '--rules', $rulePath, '--params', $parametersPath,
            '--metadata', $metadataPath, '--subscription', $script:SubscriptionId,
            '--output', 'none'
        )
        $null = Assert-AzCli -Arguments @(
            'policy', 'assignment', 'create', '--name', $script:AssignmentName,
            '--scope', $script:ResourceGroupScope, '--policy', $script:PolicyDefinitionId,
            '--params', $assignmentParametersPath, '--enforcement-mode', 'Default',
            '--metadata', $assignmentMetadataPath,
            '--subscription', $script:SubscriptionId, '--output', 'none'
        )

        Start-Sleep -Seconds 1800
    }

    It 'allows a StorageV2 account when Blob and File enabled fields are omitted' {
        $name = "t228$($script:RunId)a"
        $result = New-TestStorageAccount -Name $name -QueueKeyType 'Account' -TableKeyType 'Account'
        if ($result.ExitCode -ne 0) {
            $result.Output | Should -Match 'RequestDisallowedByPolicy'
            $result.Output | Should -Match $script:AssignmentName
        }
        $result.ExitCode | Should -Be 0

        $uri = "https://management.azure.com$($script:ResourceGroupScope)/providers/Microsoft.Storage/storageAccounts/${name}?api-version=2023-05-01"
        $deadline = [DateTime]::UtcNow.AddMinutes(5)
        do {
            $account = Assert-AzCli -Arguments @(
                'rest', '--method', 'get', '--url', $uri,
                '--subscription', $script:SubscriptionId, '--output', 'json', '--only-show-errors'
            ) | ConvertFrom-Json
            if ($account.properties.provisioningState -in @('Succeeded', 'Failed', 'Canceled')) {
                break
            }
            Start-Sleep -Seconds 5
        } while ([DateTime]::UtcNow -lt $deadline)
        $account.properties.provisioningState | Should -Be 'Succeeded'
        $account.properties.encryption.services.queue.keyType | Should -Be 'Account'
        $account.properties.encryption.services.table.keyType | Should -Be 'Account'
    }

    It 'still denies Queue encryption with a Service key' {
        $name = "t228$($script:RunId)b"
        $result = New-TestStorageAccount -Name $name -QueueKeyType 'Service' -TableKeyType 'Account'
        $result.ExitCode | Should -Not -Be 0
        $result.Output | Should -Match 'RequestDisallowedByPolicy'
        $result.Output | Should -Match $script:AssignmentName
    }

    It 'still denies Table encryption with a Service key' {
        $name = "t228$($script:RunId)c"
        $result = New-TestStorageAccount -Name $name -QueueKeyType 'Account' -TableKeyType 'Service'
        $result.ExitCode | Should -Not -Be 0
        $result.Output | Should -Match 'RequestDisallowedByPolicy'
        $result.Output | Should -Match $script:AssignmentName
    }

    It 'still denies Queue encryption with an omitted keyType' {
        $name = "t228$($script:RunId)d"
        $result = New-TestStorageAccount -Name $name -TableKeyType 'Account'
        $result.ExitCode | Should -Not -Be 0
        $result.Output | Should -Match 'RequestDisallowedByPolicy'
        $result.Output | Should -Match $script:AssignmentName
    }

    It 'still denies Table encryption with an omitted keyType' {
        $name = "t228$($script:RunId)e"
        $result = New-TestStorageAccount -Name $name -QueueKeyType 'Account'
        $result.ExitCode | Should -Not -Be 0
        $result.Output | Should -Match 'RequestDisallowedByPolicy'
        $result.Output | Should -Match $script:AssignmentName
    }

    AfterAll {
        if (-not $script:CanCleanUp) {
            return
        }

        $groups = Assert-AzCli -Arguments @(
            'group', 'list', '--subscription', $script:SubscriptionId, '--query',
            "[?name=='$($script:ResourceGroupName)']", '--output', 'json'
        ) | ConvertFrom-Json
        if ($groups.tags.'alz-issue' -eq '228') {
            $null = Assert-AzCli -Arguments @(
                'group', 'delete', '--name', $script:ResourceGroupName,
                '--subscription', $script:SubscriptionId, '--yes', '--output', 'none'
            )
        }

        $definitions = Assert-AzCli -Arguments @(
            'policy', 'definition', 'list', '--subscription', $script:SubscriptionId,
            '--query', "[?name=='$($script:PolicyDefinitionName)']", '--output', 'json'
        ) | ConvertFrom-Json
        if ($definitions.metadata.'alz-issue' -eq '228') {
            $null = Assert-AzCli -Arguments @(
                'policy', 'definition', 'delete', '--name', $script:PolicyDefinitionName,
                '--subscription', $script:SubscriptionId, '--output', 'none'
            )
        }

        $remainingGroup = Assert-AzCli -Arguments @(
            'group', 'exists', '--name', $script:ResourceGroupName,
            '--subscription', $script:SubscriptionId, '--output', 'tsv'
        )
        $remainingGroup.Trim() | Should -Be 'false'
    }
}
