[CmdletBinding()]
param (
    [Parameter()][String]$DeploymentConfigPath = "./src/data/eslzArm.test.deployment.json",
    [Parameter()][String]$esCompanyPrefix
)

Import-Module -Name Az.Storage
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

        AzTest -ResourceGroup {
            param($ResourceGroup)

            $template = @{
                '$schema'      = 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#'
                contentVersion = '1.0.0.0'
                resources      = @(
                    @{
                        type       = 'Microsoft.Storage/storageAccounts'
                        apiVersion = '2023-05-01'
                        name       = "alztest$(GenerateRandomString -Length 13)"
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
                )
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
            @{ Case = "Queue Service key"; KeyTypes = @{ EncryptionKeyTypeForQueue = "Service"; EncryptionKeyTypeForTable = "Account" } }
            @{ Case = "Table Service key"; KeyTypes = @{ EncryptionKeyTypeForQueue = "Account"; EncryptionKeyTypeForTable = "Service" } }
            @{ Case = "Queue key type omitted"; KeyTypes = @{ EncryptionKeyTypeForTable = "Account" } }
            @{ Case = "Table key type omitted"; KeyTypes = @{ EncryptionKeyTypeForQueue = "Account" } }
        ) {
            AzTest -ResourceGroup {
                param($ResourceGroup)

                $random = GenerateRandomString -Length 13
                $name = "alztest$Random"

                {
                    New-AzStorageAccount `
                        -ResourceGroupName $ResourceGroup.ResourceGroupName `
                        -Name $name `
                        -Location "uksouth" `
                        -SkuName "Standard_LRS" `
                        -Kind "StorageV2" `
                        -MinimumTlsVersion "TLS1_2" `
                        -AllowBlobPublicAccess $false `
                        -EnableHttpsTrafficOnly $true `
                        -PublicNetworkAccess "Disabled" `
                        @KeyTypes

                } | Should -Throw "*disallowed by policy*TDeny-STA-enc*"
            }
        }

        It "Should allow compliant Storage Account without Blob and File encryption fields" -Tag "allow-compliant-storage" {
            AzTest -ResourceGroup {
                param($ResourceGroup)

                $random = GenerateRandomString -Length 13
                $name = "alztest$Random"

                {
                    New-AzStorageAccount `
                        -ResourceGroupName $ResourceGroup.ResourceGroupName `
                        -Name $name `
                        -Location "uksouth" `
                        -SkuName "Standard_LRS" `
                        -Kind "StorageV2" `
                        -MinimumTlsVersion "TLS1_2" `
                        -AllowBlobPublicAccess $false `
                        -EnableHttpsTrafficOnly $true `
                        -PublicNetworkAccess "Disabled" `
                        -EncryptionKeyTypeForQueue "Account" `
                        -EncryptionKeyTypeForTable "Account"

                } | Should -Not -Throw
            }
        }
    }

    AfterAll {
        Remove-AzPolicyAssignment -Name "TDeny-STA-enc" -Scope $mangementGroupScope -Confirm:$false
    }
}
