[CmdletBinding()]
param (
    [Parameter()][String]$DeploymentConfigPath = "./src/data/eslzArm.test.deployment.json",
    [Parameter()][String]$esCompanyPrefix
)

Import-Module -Name Az.Resources
Import-Module "$($PSScriptRoot)/../../tests/utils/Policy.Utils.psm1" -Force
Import-Module "$($PSScriptRoot)/../../tests/utils/Rest.Utils.psm1" -Force
Import-Module "$($PSScriptRoot)/../../tests/utils/Test.Utils.psm1" -Force
Import-Module "$($PSScriptRoot)/../../tests/utils/Generic.Utils.psm1" -Force

Describe "Testing policy 'Deny-Storage-ServicesEncryption'" -Tag "deny-storage-servicesencryption" {

    BeforeAll {

        Set-AzContext -SubscriptionId $env:SUBSCRIPTION_ID -TenantId $env:TENANT_ID -Force

        if (-not [String]::IsNullOrEmpty($DeploymentConfigPath)) {
            Write-Information "==> Loading deployment configuration from : $DeploymentConfigPath"
            $deploymentObject = Get-Content -Path $DeploymentConfigPath | ConvertFrom-Json -AsHashTable

            $esCompanyPrefix = $deploymentObject.TemplateParameterObject.enterpriseScaleCompanyPrefix
            $mangementGroupScope = "/providers/Microsoft.Management/managementGroups/$esCompanyPrefix-corp"
        }

        $definition = Get-AzPolicyDefinition | Where-Object { $_.Name -eq 'Deny-Storage-ServicesEncryption' }
        New-AzPolicyAssignment -Name "TDeny-STA-enc" -Scope $mangementGroupScope -PolicyDefinition $definition

        function Get-StorageAccountBody {
            param([hashtable]$Services)

            $body = @{
                location   = 'uksouth'
                kind       = 'StorageV2'
                sku        = @{ name = 'Standard_LRS' }
                properties = @{
                    minimumTlsVersion        = 'TLS1_2'
                    allowBlobPublicAccess    = $false
                    supportsHttpsTrafficOnly = $true
                    publicNetworkAccess      = 'Disabled'
                }
            }
            if ($Services) {
                $body.properties.encryption = @{ keySource = 'Microsoft.Storage'; services = $Services }
            }
            return $body
        }

        AzTest -ResourceGroup {
            param($ResourceGroup)

            $resource = Get-StorageAccountBody
            $resource.type = 'Microsoft.Storage/storageAccounts'
            $resource.apiVersion = '2023-05-01'
            $resource.name = "alztest$(GenerateRandomString -Length 13)"
            $template = @{
                '$schema'      = 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#'
                contentVersion = '1.0.0.0'
                resources      = @($resource)
            }

            $enforcementDeadline = (Get-Date).AddMinutes(20)
            do {
                $validation = Test-AzResourceGroupDeployment -ResourceGroupName $ResourceGroup.ResourceGroupName -TemplateObject $template
                if (($validation | ConvertTo-Json -Depth 10) -match 'TDeny-STA-enc') {
                    return
                }
                Start-Sleep -Seconds 30
            } while ((Get-Date) -lt $enforcementDeadline)
            throw "Policy assignment 'TDeny-STA-enc' was not enforced within 20 minutes."
        }
    }

    Context "Test encryption key types on Storage Account when created" -Tag "deny-storage-servicesencryption" {

        It "Should deny non-compliant Storage Account - <Case>" -Tag "deny-noncompliant-storage" -ForEach @(
            @{ Case = "Queue Service key"; Services = @{ queue = @{ keyType = "Service" }; table = @{ keyType = "Account" } } }
            @{ Case = "Table Service key"; Services = @{ queue = @{ keyType = "Account" }; table = @{ keyType = "Service" } } }
            @{ Case = "Queue key type omitted"; Services = @{ table = @{ keyType = "Account" } } }
            @{ Case = "Table key type omitted"; Services = @{ queue = @{ keyType = "Account" } } }
        ) {
            AzTest -ResourceGroup {
                param($ResourceGroup)

                $account = Get-StorageAccountBody -Services $Services
                $path = "$($ResourceGroup.ResourceId)/providers/Microsoft.Storage/storageAccounts/alztest$(GenerateRandomString -Length 13)?api-version=2023-05-01"
                $response = Invoke-AzRestMethod -Method PUT -Path $path -Payload (ConvertTo-Json $account -Depth 10)

                $response.StatusCode | Should -Be 403
                $response.Content | Should -Match 'RequestDisallowedByPolicy'
                $response.Content | Should -Match 'TDeny-STA-enc'
            }
        }

        It "Should allow compliant Storage Account without Blob and File encryption fields" -Tag "allow-compliant-storage" {
            AzTest -ResourceGroup {
                param($ResourceGroup)

                $account = Get-StorageAccountBody -Services @{ queue = @{ keyType = "Account" }; table = @{ keyType = "Account" } }
                $path = "$($ResourceGroup.ResourceId)/providers/Microsoft.Storage/storageAccounts/alztest$(GenerateRandomString -Length 13)?api-version=2023-05-01"
                $response = Invoke-AzRestMethod -Method PUT -Path $path -Payload (ConvertTo-Json $account -Depth 10)

                $response.StatusCode | Should -BeIn 200, 202 -Because $response.Content

                $provisioningDeadline = (Get-Date).AddMinutes(5)
                do {
                    Start-Sleep -Seconds 5
                    $created = (Invoke-AzRestMethod -Method GET -Path $path).Content | ConvertFrom-Json
                } while ($created.properties.provisioningState -ne 'Succeeded' -and (Get-Date) -lt $provisioningDeadline)

                $created.properties.provisioningState | Should -Be 'Succeeded'
                $created.properties.encryption.services.blob.enabled | Should -BeTrue
                $created.properties.encryption.services.file.enabled | Should -BeTrue
                $created.properties.encryption.services.queue.keyType | Should -Be 'Account'
                $created.properties.encryption.services.table.keyType | Should -Be 'Account'
            }
        }
    }

    AfterAll {
        Remove-AzPolicyAssignment -Name "TDeny-STA-enc" -Scope $mangementGroupScope -Confirm:$false
    }
}
