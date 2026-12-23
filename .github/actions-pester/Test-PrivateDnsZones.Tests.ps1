# Static contract tests for the private DNS coverage added to Deploy-Private-DNS-Zones for Azure/Azure-Landing-Zones#461:
# Bot Service Token (built-in 6a4e6f44), Deploy-Private-DNS-Generic slots for services without a built-in policy,
# and Deploy-Private-DNS-Generic-MultiZone slots for services that need several private DNS zones.
# Also covers Deploy-Private-DNS-CognitiveServices (Azure/Azure-Landing-Zones#446), the partitioned DNS zones of Event Hubs
# and Service Bus (Azure/Azure-Landing-Zones#4359) and the Audit-PeDnsZones zone list.

BeforeDiscovery {
    $zoneWiring = @(
        # Azure/Azure-Landing-Zones#446: the OpenAI and AI Services zones of Cognitive Services private endpoints.
        @{ Key = 'azureOpenAIPrivateDnsZoneId'; Zone = 'privatelink.openai.azure.com'; OptIn = $false }
        @{ Key = 'azureAIServicesPrivateDnsZoneId'; Zone = 'privatelink.services.ai.azure.com'; OptIn = $false }
        @{ Key = 'azureBotServiceTokenPrivateDnsZoneId'; Zone = 'privatelink.token.botframework.com'; OptIn = $false }
        @{ Key = 'azureSqlServerPrivateDnsZoneId'; Zone = 'privatelink.database.windows.net'; OptIn = $false }
        @{ Key = 'azureApiManagementPrivateDnsZoneId'; Zone = 'privatelink.azure-api.net'; OptIn = $false }
        @{ Key = 'azureMySQLPrivateDnsZoneId'; Zone = 'privatelink.mysql.database.azure.com'; OptIn = $false }
        @{ Key = 'azurePostgreSQLPrivateDnsZoneId'; Zone = 'privatelink.postgres.database.azure.com'; OptIn = $false }
        @{ Key = 'azureCosmosPostgreSQLPrivateDnsZoneId'; Zone = 'privatelink.postgres.cosmos.azure.com'; OptIn = $false }
        @{ Key = 'azureDigitalTwinsPrivateDnsZoneId'; Zone = 'privatelink.digitaltwins.azure.net'; OptIn = $false }
        @{ Key = 'azureManagedHSMPrivateDnsZoneId'; Zone = 'privatelink.managedhsm.azure.net'; OptIn = $false }
        @{ Key = 'azurePurviewAccountPrivateDnsZoneId'; Zone = 'privatelink.purview.azure.com'; OptIn = $false }
        @{ Key = 'azurePurviewPortalPrivateDnsZoneId'; Zone = 'privatelink.purviewstudio.azure.com'; OptIn = $false }
        @{ Key = 'azureHealthDataServicesPrivateDnsZoneId'; Zone = 'privatelink.azurehealthcareapis.com'; OptIn = $false }
        @{ Key = 'azureHealthDataServicesDicomPrivateDnsZoneId'; Zone = 'privatelink.dicom.azurehealthcareapis.com'; OptIn = $false }
        @{ Key = 'azurePowerBIAnalysisPrivateDnsZoneId'; Zone = 'privatelink.analysis.windows.net'; OptIn = $false }
        @{ Key = 'azurePowerBIDedicatedPrivateDnsZoneId'; Zone = 'privatelink.pbidedicated.windows.net'; OptIn = $false }
        # Opt-in in dnsZoneNames mode (default entry ''): the Terraform and Bicep hub modules do not create this zone. In
        # explicit-ID mode, it gets a placeholder ID in the Library assignment like the other zones; the initiative
        # parameter description tells consumers to set it to '' if they don't create the zone.
        @{ Key = 'azurePowerBIPowerQueryPrivateDnsZoneId'; Zone = 'privatelink.prod.powerquery.microsoft.com'; OptIn = $true }
    )
    # Azure/Azure-Landing-Zones#4359: the partitioned DNS zones of Event Hubs and Service Bus. Opt-in like Power Query, because
    # the Terraform and Bicep hub modules do not create them yet, but through the zone ID parameter only, in both modes.
    $partitionedZones = @(
        @{
            Key = 'azureEventHubNamespacePartitionedPrivateDnsZoneId'; Zone = 'privatelink.eventhubs.azure.net'
            ReferenceId = 'DINE-Private-DNS-Azure-EventHubNamespace'; LegacyKey = 'azureEventHubNamespacePrivateDnsZoneId'
        }
        @{
            Key = 'azureServiceBusNamespacePartitionedPrivateDnsZoneId'; Zone = 'privatelink.servicebus.azure.net'
            ReferenceId = 'DINE-Private-DNS-Azure-ServiceBusNamespace'; LegacyKey = 'azureServiceBusNamespacePrivateDnsZoneId'
        }
    )
    $genericSlots = @(
        @{ Reference = 'DINE-Private-DNS-Azure-SqlServer'; Key = 'azureSqlServerPrivateDnsZoneId'; ResourceType = 'Microsoft.Sql/servers'; GroupId = 'sqlServer' }
        @{ Reference = 'DINE-Private-DNS-Azure-ApiManagement'; Key = 'azureApiManagementPrivateDnsZoneId'; ResourceType = 'Microsoft.ApiManagement/service'; GroupId = 'Gateway' }
        @{ Reference = 'DINE-Private-DNS-Azure-MySQL'; Key = 'azureMySQLPrivateDnsZoneId'; ResourceType = 'Microsoft.DBforMySQL/flexibleServers'; GroupId = 'mysqlServer' }
        @{ Reference = 'DINE-Private-DNS-Azure-PostgreSQL'; Key = 'azurePostgreSQLPrivateDnsZoneId'; ResourceType = 'Microsoft.DBforPostgreSQL/flexibleServers'; GroupId = 'postgresqlServer' }
        @{ Reference = 'DINE-Private-DNS-Azure-CosmosPostgreSQL'; Key = 'azureCosmosPostgreSQLPrivateDnsZoneId'; ResourceType = 'Microsoft.DBforPostgreSQL/serverGroupsv2'; GroupId = 'coordinator' }
        @{ Reference = 'DINE-Private-DNS-Azure-DigitalTwins'; Key = 'azureDigitalTwinsPrivateDnsZoneId'; ResourceType = 'Microsoft.DigitalTwins/digitalTwinsInstances'; GroupId = 'API' }
        @{ Reference = 'DINE-Private-DNS-Azure-ManagedHSM'; Key = 'azureManagedHSMPrivateDnsZoneId'; ResourceType = 'Microsoft.KeyVault/managedHSMs'; GroupId = 'managedhsm' }
        @{ Reference = 'DINE-Private-DNS-Azure-Purview-Account'; Key = 'azurePurviewAccountPrivateDnsZoneId'; ResourceType = 'Microsoft.Purview/accounts'; GroupId = 'account' }
        @{ Reference = 'DINE-Private-DNS-Azure-Purview-Portal'; Key = 'azurePurviewPortalPrivateDnsZoneId'; ResourceType = 'Microsoft.Purview/accounts'; GroupId = 'portal' }
        # Azure/Azure-Landing-Zones#4359: Relay and Notification Hubs private endpoints also use the group ID 'namespace' and
        # privatelink.servicebus.windows.net. The Event Hubs and Service Bus built-ins covered them; these keep that coverage.
        @{ Reference = 'DINE-Private-DNS-Azure-RelayNamespace'; Key = 'azureServiceBusNamespacePrivateDnsZoneId'; ResourceType = 'Microsoft.Relay/namespaces'; GroupId = 'namespace' }
        @{ Reference = 'DINE-Private-DNS-Azure-NotificationHubsNamespace'; Key = 'azureServiceBusNamespacePrivateDnsZoneId'; ResourceType = 'Microsoft.NotificationHubs/namespaces'; GroupId = 'namespace' }
    )
}

BeforeAll {
    $repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
    function Get-RepoJson([string]$Path) { Get-Content -Raw (Join-Path $repoRoot $Path) | ConvertFrom-Json -AsHashtable -Depth 100 }
    $initiative = Get-RepoJson 'src/resources/Microsoft.Authorization/policySetDefinitions/Deploy-Private-DNS-Zones.json'
    $generic = Get-RepoJson 'src/resources/Microsoft.Authorization/policyDefinitions/Deploy-Private-DNS-Generic.json'
    $policy = Get-RepoJson 'src/resources/Microsoft.Authorization/policyDefinitions/Deploy-Private-DNS-Generic-MultiZone.json'
    $assignment = Get-RepoJson 'eslzArm/managementGroupTemplates/policyAssignments/DINE-PrivateDNSZonesPolicyAssignment.json'
    $assignedParameters = @($assignment.resources | Where-Object type -EQ 'Microsoft.Authorization/policyAssignments')[0].properties.parameters
    $hubZoneLists = @('eslzArm/eslz-portal.json', 'eslzArm/eslzArm.terraform-sync.param.json', 'eslzArm/eslzArm.test.param.hns.json') |
        ForEach-Object { @{ Path = $_; Text = Get-Content -Raw (Join-Path $repoRoot $_) } }
    $customDefinitionPrefix = '/providers/Microsoft.Management/managementGroups/contoso/providers/Microsoft.Authorization/policyDefinitions/'
    $rule = $policy.properties.policyRule
    $details = $rule.then.details
    $template = $details.deployment.properties.template
    $zoneParameters = @('privateDnsZoneId', 'privateDnsZoneId2', 'privateDnsZoneId3', 'privateDnsZoneId4')
    function Get-Reference([string]$Id) { , @($initiative.properties.policyDefinitions | Where-Object policyDefinitionReferenceId -EQ $Id) }
    # dnsZoneNames lookup that skips an empty zone name. Plain property access on purpose: terraform-provider-alz
    # (alzlib / goarmfunctions) cannot evaluate union() or createObject() and would skip the zone role assignment.
    function Get-ZoneNameExpression([string]$Key) { "if(empty(parameters('dnsZoneNames').$Key), ''" }
    $alzlibFunctions = 'if', 'equals', 'parameters', 'format', 'replace', 'toLower', 'concat', 'empty'
}

Describe 'Private DNS zone wiring <Key>' -ForEach $zoneWiring {
    It 'is an optional initiative parameter with the expected dnsZoneNames default' {
        $parameter = $initiative.properties.parameters[$Key]
        $parameter.type | Should -Be 'string'
        $parameter.defaultValue | Should -Be ''
        $parameter.metadata.strongType | Should -Be 'Microsoft.Network/privateDnsZones'
        $initiative.properties.parameters.dnsZoneNames.defaultValue.ContainsKey($Key) | Should -BeTrue
        $initiative.properties.parameters.dnsZoneNames.defaultValue[$Key] | Should -Be ($OptIn ? '' : $Zone)
    }

    It 'is passed by the Portal assignment only if the Portal hub creates the zone' {
        # contains() only: an empty list (no zones created) passes '' instead of the ID of a zone that may not exist,
        # so the reference stays disabled.
        $assignment.variables.policyParameterMapping[$Key] | Should -Be "[if(contains(parameters('privateDnsZonesToDeploy'), '$Zone'), concat(variables('baseId'), '$Zone'), '')]"
        $assignedParameters[$Key].value | Should -Be "[variables('policyParameterMapping').$Key]"
        foreach ($list in $hubZoneLists) {
            $list.Text | Should -Match ([regex]::Escape('"' + $Zone + '"')) -Because $list.Path
        }
    }

    It 'is in the default zone list of the assignment template' {
        # The default applies when no list is passed: the Azure Landing Zones Library generates its assignment from
        # this template that way, so every zone ID, including the opt-in one, gets a placeholder ID like the zone IDs of
        # earlier versions.
        $assignment.parameters.privateDnsZonesToDeploy.defaultValue | Should -Contain $Zone
    }
}

Describe 'Partitioned DNS zone <Key>' -ForEach $partitionedZones {
    It 'is an optional zone ID parameter without a dnsZoneNames entry' {
        # A dnsZoneNames entry would break the custom dnsZoneNames objects of earlier versions (see 'keeps the
        # dnsZoneNames entries of 2.6.2'), so both modes use the zone ID parameter as passed.
        $parameter = $initiative.properties.parameters[$Key]
        $parameter.type | Should -Be 'string'
        $parameter.defaultValue | Should -Be ''
        $parameter.metadata.strongType | Should -Be 'Microsoft.Network/privateDnsZones'
        $initiative.properties.parameters.dnsZoneNames.defaultValue.ContainsKey($Key) | Should -BeFalse
    }

    It 'is the second zone of the MultiZone reference in both modes' {
        $reference = (Get-Reference $ReferenceId)[0]
        $reference.parameters.privateDnsZoneId2.value | Should -Be "[[parameters('$Key')]"
        $reference.parameters.effect.value | Should -Be ("[[if(empty(if(equals(parameters('dnsZoneSubscriptionId'), ''), concat(parameters('$LegacyKey'), parameters('$Key')), " +
            "concat(parameters('dnsZoneNames').$LegacyKey, parameters('$Key')))), 'Disabled', parameters('effect'))]")
    }

    It 'is passed by the Portal assignment if the Portal hub creates the zone, and as an empty string by the Library assignment' {
        $assignment.variables.policyParameterMapping[$Key] | Should -Be "[if(contains(parameters('privateDnsZonesToDeploy'), '$Zone'), concat(variables('baseId'), '$Zone'), '')]"
        $assignedParameters[$Key].value | Should -Be "[variables('policyParameterMapping').$Key]"
        foreach ($listPath in 'eslzArm/eslz-portal.json', 'eslzArm/eslzArm.test.param.hns.json') {
            ($hubZoneLists | Where-Object Path -EQ $listPath).Text | Should -Match ([regex]::Escape('"' + $Zone + '"')) -Because $listPath
        }
        # The Library generates its assignment with the default zone list: without the zone it passes '' instead of a
        # placeholder ID, which would make the zone group deployments fail until replaced.
        $assignment.parameters.privateDnsZonesToDeploy.defaultValue | Should -Not -Contain $Zone
    }
}

Describe 'Bot Service Token reference' {
    It 'uses built-in 6a4e6f44 with the Token group ID' {
        $references = Get-Reference 'DINE-Private-DNS-Azure-BotService-Token'
        $references.Count | Should -Be 1
        $reference = $references[0]
        $reference.policyDefinitionId | Should -Be '/providers/Microsoft.Authorization/policyDefinitions/6a4e6f44-f2af-4082-9702-033c9e88b9f8'
        $reference.definitionVersion | Should -Be '1.*.*'
        @($reference.parameters.Keys | Sort-Object) | Should -Be @('effect', 'privateDnsZoneId', 'privateEndpointGroupId')
        $reference.parameters.privateEndpointGroupId.value | Should -Be 'Token'
        $reference.parameters.privateDnsZoneId.value | Should -Match ([regex]::Escape((Get-ZoneNameExpression 'azureBotServiceTokenPrivateDnsZoneId')))
        $reference.parameters.effect.value | Should -Match ([regex]::Escape("parameters('azureBotServiceTokenPrivateDnsZoneId')"))
        $reference.parameters.effect.value | Should -Match "'Disabled', parameters\('effect'\)"
    }

    It 'keeps the existing Bot reference on the built-in default group ID' {
        $references = Get-Reference 'DINE-Private-DNS-Azure-BotService'
        $references.Count | Should -Be 1
        $references[0].policyDefinitionId | Should -Be '/providers/Microsoft.Authorization/policyDefinitions/6a4e6f44-f2af-4082-9702-033c9e88b9f8'
        $references[0].parameters.ContainsKey('privateEndpointGroupId') | Should -BeFalse
        $references[0].parameters.effect.value | Should -Be "[[parameters('effect')]"
    }
}

Describe 'Managed Redis reference' {
    It 'uses the Managed Redis built-in policy with the expected parameters' {
        $references = Get-Reference 'DINE-Private-DNS-Azure-ManagedRedis'
        $references.Count | Should -Be 1
        $reference = $references[0]
        $reference.policyDefinitionId | Should -Be '/providers/Microsoft.Authorization/policyDefinitions/7473e756-98d9-4d10-9a22-8101ef32cd74'
        $reference.definitionVersion | Should -Be '1.*.*'
        @($reference.parameters.Keys | Sort-Object) | Should -Be @('effect', 'privateDnsZoneId')
    }

    It 'keeps Managed Redis DNS configuration optional with the expected zone name' {
        $key = 'azureManagedRedisPrivateDnsZoneId'
        $parameter = $initiative.properties.parameters[$key]
        $parameter.type | Should -Be 'string'
        $parameter.defaultValue | Should -Be ''
        $parameter.metadata.strongType | Should -Be 'Microsoft.Network/privateDnsZones'
        $initiative.properties.parameters.dnsZoneNames.defaultValue[$key] | Should -Be 'privatelink.redis.azure.net'
    }

    It 'preserves direct DNS IDs and skips empty centralized DNS zone names' {
        $reference = (Get-Reference 'DINE-Private-DNS-Azure-ManagedRedis')[0]
        $expected = "[[if(equals(parameters('dnsZoneSubscriptionId'), ''), parameters('azureManagedRedisPrivateDnsZoneId'), if(empty(parameters('dnsZoneNames').azureManagedRedisPrivateDnsZoneId), '', format('/subscriptions/{0}/resourceGroups/{1}/providers/{2}/{3}', parameters('dnsZoneSubscriptionId'), toLower(parameters('dnsZoneResourceGroupName')), parameters('dnsZoneResourceType'), replace(replace(parameters('dnsZoneNames').azureManagedRedisPrivateDnsZoneId, '{regionName}', parameters('dnsZoneRegion')), '{regionCode}', parameters('dnzZoneRegionShortNames')[parameters('dnsZoneRegion')]))))]"
        $reference.parameters.privateDnsZoneId.value | Should -BeExactly $expected
    }

    It 'disables the policy when the selected Managed Redis DNS configuration is empty' {
        $reference = (Get-Reference 'DINE-Private-DNS-Azure-ManagedRedis')[0]
        $expected = "[[if(empty(if(equals(parameters('dnsZoneSubscriptionId'), ''), parameters('azureManagedRedisPrivateDnsZoneId'), parameters('dnsZoneNames').azureManagedRedisPrivateDnsZoneId)), 'Disabled', parameters('effect'))]"
        $reference.parameters.effect.value | Should -BeExactly $expected
    }
}

Describe 'Deploy-Private-DNS-Generic' {
    It 'matches a wildcard or an exact private endpoint location' {
        [version]$generic.properties.metadata.version | Should -BeGreaterOrEqual ([version]'2.2.0')
        $location = $generic.properties.policyRule.if.allOf[0].anyOf
        $location.Count | Should -Be 2
        $location[0].value | Should -Be "[[parameters('location')]"
        $location[0].equals | Should -Be '*'
        $location[1].field | Should -Be 'location'
        $location[1].equals | Should -Be "[[parameters('location')]"
    }

    It 'deploys into the endpoint location and grants permissions on the zone' {
        $generic.properties.policyRule.then.details.deployment.properties.parameters.location.value | Should -Be "[[field('location')]"
        $generic.properties.parameters.privateDnsZoneId.metadata.assignPermissions | Should -BeTrue
    }
}

Describe 'Generic private DNS slot <Reference>' -ForEach $genericSlots {
    It 'uses Deploy-Private-DNS-Generic with fixed resource type, group ID and wildcard location' {
        $references = Get-Reference $Reference
        $references.Count | Should -Be 1
        $reference = $references[0]
        $reference.policyDefinitionId | Should -Be ($customDefinitionPrefix + 'Deploy-Private-DNS-Generic')
        $reference.definitionVersion | Should -Be '1.*.*'
        $reference.parameters.resourceType.value | Should -Be $ResourceType
        $reference.parameters.groupId.value | Should -Be $GroupId
        $reference.parameters.location.value | Should -Be '*'
        foreach ($name in $reference.parameters.Keys) { $generic.properties.parameters.Keys | Should -Contain $name }
    }

    It 'skips an empty dnsZoneNames entry and is disabled when the zone is empty' {
        $reference = (Get-Reference $Reference)[0]
        $reference.parameters.privateDnsZoneId.value | Should -Match ([regex]::Escape((Get-ZoneNameExpression $Key)))
        $reference.parameters.effect.value | Should -Match ([regex]::Escape("parameters('$Key')"))
        $reference.parameters.effect.value | Should -Match "'Disabled', parameters\('effect'\)"
    }
}

Describe 'Deploy-Private-DNS-Generic-MultiZone' {
    BeforeAll {
        $slots = @(
            @{
                Reference = 'DINE-Private-DNS-Azure-HealthDataServices'
                ResourceType = 'Microsoft.HealthcareApis/workspaces'
                GroupId = 'healthcareworkspace'
                Keys = @('azureHealthDataServicesPrivateDnsZoneId', 'azureHealthDataServicesDicomPrivateDnsZoneId')
            }
            @{
                Reference = 'DINE-Private-DNS-Azure-PowerBI'
                ResourceType = 'Microsoft.PowerBI/privateLinkServicesForPowerBI'
                GroupId = 'tenant'
                Keys = @('azurePowerBIAnalysisPrivateDnsZoneId', 'azurePowerBIDedicatedPrivateDnsZoneId', 'azurePowerBIPowerQueryPrivateDnsZoneId')
            }
            @{
                Reference = 'DINE-Private-DNS-Azure-EventHubNamespace'
                ResourceType = 'Microsoft.EventHub/namespaces'
                GroupId = 'namespace'
                Keys = @('azureEventHubNamespacePrivateDnsZoneId')
                # The partitioned DNS zone, by zone ID only (see 'Partitioned DNS zone <Key>').
                ZoneIdOnly = 'privateDnsZoneId2'
            }
            @{
                Reference = 'DINE-Private-DNS-Azure-ServiceBusNamespace'
                ResourceType = 'Microsoft.ServiceBus/namespaces'
                GroupId = 'namespace'
                Keys = @('azureServiceBusNamespacePrivateDnsZoneId')
                ZoneIdOnly = 'privateDnsZoneId2'
            }
        )
    }

    It 'exposes four optional string zone IDs with assignPermissions' {
        foreach ($name in $zoneParameters) {
            $parameter = $policy.properties.parameters[$name]
            $parameter.type | Should -Be 'String'
            $parameter.ContainsKey('defaultValue') | Should -BeTrue
            $parameter.defaultValue | Should -Be ''
            $parameter.metadata.strongType | Should -Be 'Microsoft.Network/privateDnsZones'
            $parameter.metadata.assignPermissions | Should -BeTrue
        }
    }

    It 'excludes all-empty zone assignments from evaluation' {
        $guard = @($rule.if.allOf | Where-Object { $_.ContainsKey('value') })
        $guard.Count | Should -Be 1
        $guard[0].value | Should -Be "[[concat(parameters('privateDnsZoneId'), parameters('privateDnsZoneId2'), parameters('privateDnsZoneId3'), parameters('privateDnsZoneId4'))]"
        $guard[0].notEquals | Should -Be ''
    }

    It 'supports wildcard or exact location without deploying into the wildcard location' {
        $location = @($rule.if.allOf | Where-Object { $_.ContainsKey('anyOf') -and $_.anyOf[0].ContainsKey('value') })[0].anyOf
        $location[0].value | Should -Be "[[parameters('location')]"
        $location[0].equals | Should -Be '*'
        $location[1].field | Should -Be 'location'
        $location[1].equals | Should -Be "[[parameters('location')]"
        $details.deployment.properties.parameters.location.value | Should -Be "[[field('location')]"
    }

    It 'requires resource type and group ID within the same automatic or manual connection' {
        $connections = @($rule.if.allOf | Where-Object { $_.ContainsKey('anyOf') -and $_.anyOf[0].ContainsKey('count') })[0].anyOf
        $connections.Count | Should -Be 2
        for ($i = 0; $i -lt 2; $i++) {
            $property = @('privateLinkServiceConnections', 'manualPrivateLinkServiceConnections')[$i]
            $prefix = "Microsoft.Network/privateEndpoints/$property"
            $connections[$i].count.field | Should -Be "$prefix`[*]"
            $where = $connections[$i].count.where.allOf
            $where[0].field | Should -Be "$prefix`[*].privateLinkServiceId"
            $where[0].contains | Should -Be "[[parameters('resourceType')]"
            $where[1].field | Should -Be "$prefix`[*].groupIds[*]"
            $where[1].equals | Should -Be "[[parameters('groupId')]"
            $connections[$i].greaterOrEquals | Should -Be 1
        }
    }

    It 'preserves workload-owned groups and checks every supplied zone in deployedByPolicy' {
        $existence = $details.existenceCondition.anyOf
        $existence[0].field | Should -Be 'name'
        $existence[0].notEquals | Should -Be 'deployedByPolicy'
        $checks = $existence[1].allOf
        $checks.Count | Should -Be 4
        for ($i = 0; $i -lt 4; $i++) {
            $expression = "[[parameters('$($zoneParameters[$i])')]"
            $checks[$i].anyOf[0].value | Should -Be $expression
            $checks[$i].anyOf[0].equals | Should -Be ''
            $check = $checks[$i].anyOf[1]
            $check.count.field | Should -Be 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups/privateDnsZoneConfigs[*]'
            $check.count.where.field | Should -Be 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups/privateDnsZoneConfigs[*].privateDnsZoneId'
            $check.count.where.equals | Should -Be $expression
            $check.greaterOrEquals | Should -Be 1
        }
    }

    It 'filters all four empty slots from the single deployedByPolicy resource' {
        $template.resources.Count | Should -Be 1
        $template.resources[0].name | Should -Be "[[concat(parameters('privateEndpointName'), '/deployedByPolicy')]"
        $parts = for ($i = 0; $i -lt 4; $i++) {
            $name = $zoneParameters[$i]
            $config = "zoneConfig$($i + 1)"
            $template.variables[$config].properties.privateDnsZoneId | Should -Be "[[parameters('$name')]"
            $details.deployment.properties.parameters[$name].value | Should -Be "[[parameters('$name')]"
            "if(empty(parameters('$name')), createArray(), createArray(variables('$config')))"
        }
        $template.resources[0].properties.privateDnsZoneConfigs | Should -Be ("[[concat(" + ($parts -join ', ') + ")]")
    }

    It 'wires each service to exactly one MultiZone reference with guarded zone IDs' {
        foreach ($slot in $slots) {
            $references = Get-Reference $slot.Reference
            $references.Count | Should -Be 1
            $reference = $references[0]
            $reference.policyDefinitionId | Should -Be ($customDefinitionPrefix + 'Deploy-Private-DNS-Generic-MultiZone')
            $reference.definitionVersion | Should -Be '1.*.*'
            $reference.parameters.resourceType.value | Should -Be $slot.ResourceType
            $reference.parameters.groupId.value | Should -Be $slot.GroupId
            $reference.parameters.location.value | Should -Be '*'
            $reference.parameters.effect.value | Should -Match "'Disabled', parameters\('effect'\)"
            for ($i = 0; $i -lt $zoneParameters.Count; $i++) {
                if ($i -ge $slot.Keys.Count) {
                    if ($slot.ZoneIdOnly -eq $zoneParameters[$i]) { continue }
                    # Unused slots evaluate to '': alzlib needs every assignPermissions parameter and cannot parse "".
                    $reference.parameters[$zoneParameters[$i]].value | Should -Be "[['']"
                    continue
                }
                $key = $slot.Keys[$i]
                $reference.parameters[$zoneParameters[$i]].value | Should -Match ([regex]::Escape((Get-ZoneNameExpression $key)))
                $reference.parameters.effect.value | Should -Match ([regex]::Escape("parameters('$key')"))
            }
        }
    }
}

Describe 'Deploy-Private-DNS-Zones invariants' {
    It 'has unique policy definition reference IDs' {
        $duplicates = @($initiative.properties.policyDefinitions.policyDefinitionReferenceId | Group-Object | Where-Object Count -GT 1)
        $duplicates.Count | Should -Be 0 -Because ($duplicates.Name -join ', ')
    }

    It 'maps each resource type and group ID to at most one custom slot' {
        $slots = @($initiative.properties.policyDefinitions |
                Where-Object { $_.parameters.ContainsKey('resourceType') } |
                ForEach-Object { "$($_.parameters.resourceType.value)|$($_.parameters.groupId.value)".ToLowerInvariant() })
        $slots.Count | Should -BeGreaterThan 0
        @($slots | Group-Object | Where-Object Count -GT 1).Count | Should -Be 0
    }

    It 'only references initiative parameters that exist' {
        $missing = foreach ($reference in $initiative.properties.policyDefinitions) {
            foreach ($name in $reference.parameters.Keys) {
                foreach ($match in [regex]::Matches([string]$reference.parameters[$name].value, "parameters\('([^']+)'\)")) {
                    if (-not $initiative.properties.parameters.ContainsKey($match.Groups[1].Value)) {
                        "$($reference.policyDefinitionReferenceId)/$name -> $($match.Groups[1].Value)"
                    }
                }
            }
        }
        @($missing).Count | Should -Be 0 -Because ($missing -join '; ')
    }

    It 'receives only known parameters from the Portal assignment' {
        foreach ($name in $assignedParameters.Keys) { $initiative.properties.parameters.Keys | Should -Contain $name }
        foreach ($name in $assignment.variables.policyParameterMapping.Keys) { $assignedParameters.Keys | Should -Contain $name }
    }

    It 'has a Private DNS assignment template in every cloud that accepts the parameters eslzArm.json passes' {
        # eslzArm.json selects the template by cloud (US Gov: gov/fairfaxDINE-...). ARM rejects a nested deployment
        # that passes a parameter its template does not declare.
        $eslzArm = Get-RepoJson 'eslzArm/eslzArm.json'
        $templates = $eslzArm.variables.azPrivateDnsPolicyAssignmentMapping
        $deployments = @($eslzArm.resources | Where-Object { $_.properties.templateLink.uri -eq "[variables('deploymentUris').privateDnsZonePolicyAssignment]" })
        $templates.Count | Should -BeGreaterThan 1
        $deployments.Count | Should -BeGreaterThan 0
        $problems = foreach ($path in $templates.Values) {
            $declared = (Get-RepoJson "eslzArm/$path").parameters
            foreach ($deployment in $deployments) {
                $passed = $deployment.properties.parameters
                foreach ($name in $passed.Keys) {
                    if (-not $declared.ContainsKey($name)) { "$path does not declare $name" }
                }
                foreach ($name in $declared.Keys) {
                    if (-not $declared[$name].ContainsKey('defaultValue') -and -not $passed.ContainsKey($name)) { "$path requires $name, which eslzArm.json does not pass" }
                }
            }
        }
        @($problems).Count | Should -Be 0 -Because ($problems -join '; ')
    }

    It 'is passed the zones the Portal creates by every eslzArm.json deployment of the Private DNS assignment' {
        # Otherwise the template default zone list would pass the IDs of zones that the Portal does not create.
        $eslzArm = Get-RepoJson 'eslzArm/eslzArm.json'
        $deployments = @($eslzArm.resources | Where-Object { $_.properties.templateLink.uri -eq "[variables('deploymentUris').privateDnsZonePolicyAssignment]" })
        $deployments.Count | Should -BeGreaterThan 0
        foreach ($deployment in $deployments) { $deployment.properties.parameters.Keys | Should -Contain 'privateDnsZonesToDeploy' }
    }

    It 'defines every dnsZoneNames entry that a reference reads' {
        $names = $initiative.properties.parameters.dnsZoneNames.defaultValue
        $missing = foreach ($reference in $initiative.properties.policyDefinitions) {
            foreach ($name in $reference.parameters.Keys) {
                foreach ($match in [regex]::Matches([string]$reference.parameters[$name].value, "parameters\('dnsZoneNames'\)\.(\w+)")) {
                    if (-not $names.ContainsKey($match.Groups[1].Value)) { "$($reference.policyDefinitionReferenceId)/$name -> $($match.Groups[1].Value)" }
                }
            }
        }
        @($missing).Count | Should -Be 0 -Because ($missing -join '; ')
    }

    It 'keeps the dnsZoneNames entries of 2.6.2' {
        # A custom dnsZoneNames object replaces the default as a whole, so a reference that reads an entry added later
        # cannot be evaluated with an object written for an earlier version. Azure Policy then denies the requests in the
        # assignment scope that the reference applies to (InvalidPolicyParameters): for this initiative, every private
        # endpoint. alzlib (goarmfunctions v0.3.0) cannot evaluate contains() to guard such a read: add a zone as a zone
        # ID parameter that both modes use as passed instead, like azureEventHubNamespacePartitionedPrivateDnsZoneId.
        $entries262 = @(
            'azureAcrPrivateDnsZoneId', 'azureAcrDataPrivateDnsZoneId', 'azureAIServicesPrivateDnsZoneId',
            'azureApiManagementPrivateDnsZoneId', 'azureAppPrivateDnsZoneId', 'azureAppServicesPrivateDnsZoneId',
            'azureArcGuestconfigurationPrivateDnsZoneId', 'azureArcHybridResourceProviderPrivateDnsZoneId',
            'azureArcKubernetesConfigurationPrivateDnsZoneId', 'azureAsrPrivateDnsZoneId',
            'azureAutomationDSCHybridPrivateDnsZoneId', 'azureAutomationWebhookPrivateDnsZoneId',
            'azureBatchPrivateDnsZoneId', 'azureBotServicePrivateDnsZoneId',
            'azureBotServiceTokenPrivateDnsZoneId', 'azureCognitiveSearchPrivateDnsZoneId',
            'azureCognitiveServicesPrivateDnsZoneId', 'azureCosmosCassandraPrivateDnsZoneId',
            'azureCosmosGremlinPrivateDnsZoneId', 'azureCosmosMongoPrivateDnsZoneId',
            'azureCosmosPostgreSQLPrivateDnsZoneId', 'azureCosmosSQLPrivateDnsZoneId',
            'azureCosmosTablePrivateDnsZoneId', 'azureDataExplorerPrivateDnsZoneId',
            'azureDataFactoryPortalPrivateDnsZoneId', 'azureDataFactoryPrivateDnsZoneId',
            'azureDatabricksPrivateDnsZoneId', 'azureDigitalTwinsPrivateDnsZoneId',
            'azureDiskAccessPrivateDnsZoneId', 'azureEventGridDomainsPrivateDnsZoneId',
            'azureEventGridTopicsPrivateDnsZoneId', 'azureEventHubNamespacePrivateDnsZoneId',
            'azureFilePrivateDnsZoneId', 'azureHDInsightPrivateDnsZoneId',
            'azureHealthDataServicesDicomPrivateDnsZoneId', 'azureHealthDataServicesPrivateDnsZoneId',
            'azureIotCentralPrivateDnsZoneId', 'azureIotDeviceupdatePrivateDnsZoneId',
            'azureIotHubsPrivateDnsZoneId', 'azureIotPrivateDnsZoneId', 'azureKeyVaultPrivateDnsZoneId',
            'azureKubernetesManagementPrivateDnsZoneId', 'azureMachineLearningWorkspacePrivateDnsZoneId',
            'azureMachineLearningWorkspaceSecondPrivateDnsZoneId', 'azureManagedGrafanaWorkspacePrivateDnsZoneId',
            'azureManagedHSMPrivateDnsZoneId', 'azureMediaServicesKeyPrivateDnsZoneId',
            'azureMediaServicesLivePrivateDnsZoneId', 'azureMediaServicesStreamPrivateDnsZoneId',
            'azureMigratePrivateDnsZoneId', 'azureMonitorPrivateDnsZoneId1', 'azureMonitorPrivateDnsZoneId2',
            'azureMonitorPrivateDnsZoneId3', 'azureMonitorPrivateDnsZoneId4', 'azureMonitorPrivateDnsZoneId5',
            'azureMySQLPrivateDnsZoneId', 'azureOpenAIPrivateDnsZoneId', 'azurePostgreSQLPrivateDnsZoneId',
            'azurePowerBIAnalysisPrivateDnsZoneId', 'azurePowerBIDedicatedPrivateDnsZoneId',
            'azurePowerBIPowerQueryPrivateDnsZoneId', 'azurePurviewAccountPrivateDnsZoneId',
            'azurePurviewPortalPrivateDnsZoneId', 'azureRedisCachePrivateDnsZoneId',
            'azureManagedRedisPrivateDnsZoneId', 'azureServiceBusNamespacePrivateDnsZoneId',
            'azureSignalRPrivateDnsZoneId', 'azureSiteRecoveryBackupPrivateDnsZoneId',
            'azureSiteRecoveryBlobPrivateDnsZoneId', 'azureSiteRecoveryQueuePrivateDnsZoneId',
            'azureSqlServerPrivateDnsZoneId', 'azureStorageBlobPrivateDnsZoneId',
            'azureStorageBlobSecPrivateDnsZoneId', 'azureStorageDFSPrivateDnsZoneId',
            'azureStorageDFSSecPrivateDnsZoneId', 'azureStorageFilePrivateDnsZoneId',
            'azureStorageQueuePrivateDnsZoneId', 'azureStorageQueueSecPrivateDnsZoneId',
            'azureStorageStaticWebPrivateDnsZoneId', 'azureStorageStaticWebSecPrivateDnsZoneId',
            'azureStorageTablePrivateDnsZoneId', 'azureStorageTableSecondaryPrivateDnsZoneId',
            'azureSynapseDevPrivateDnsZoneId', 'azureSynapseSQLPrivateDnsZoneId',
            'azureSynapseSQLODPrivateDnsZoneId', 'azureVirtualDesktopHostpoolPrivateDnsZoneId',
            'azureVirtualDesktopWorkspacePrivateDnsZoneId', 'azureWebPrivateDnsZoneId'
        )
        $added = @($initiative.properties.parameters.dnsZoneNames.defaultValue.Keys | Where-Object { $_ -notin $entries262 })
        $added.Count | Should -Be 0 -Because "dnsZoneNames entries added after 2.6.2: $($added -join ', ')"
    }

    It 'only uses functions alzlib can evaluate in zone ID parameters' {
        # terraform-provider-alz evaluates these with alzlib (goarmfunctions v0.3.0) to create the policy role
        # assignments; any other function is a warning and the zone gets no role assignment.
        $unsupported = foreach ($reference in $initiative.properties.policyDefinitions) {
            foreach ($name in $reference.parameters.Keys | Where-Object { $_ -notlike 'effect*' }) {
                $expression = [regex]::Replace([string]$reference.parameters[$name].value, "'(?:[^']|'')*'", "''")
                foreach ($match in [regex]::Matches($expression, '([A-Za-z_]\w*)\s*\(')) {
                    if ($match.Groups[1].Value -cnotin $alzlibFunctions) { "$($reference.policyDefinitionReferenceId)/$name -> $($match.Groups[1].Value)" }
                }
            }
        }
        @($unsupported).Count | Should -Be 0 -Because ($unsupported -join '; ')
    }

    It 'passes every assignPermissions parameter of the ALZ custom definitions it references' {
        # alzlib reports a role assignment error for each assignPermissions parameter a reference does not pass.
        $missing = foreach ($reference in $initiative.properties.policyDefinitions | Where-Object { $_.policyDefinitionId.StartsWith($customDefinitionPrefix) }) {
            $definition = Get-RepoJson "src/resources/Microsoft.Authorization/policyDefinitions/$(($reference.policyDefinitionId -split '/')[-1]).json"
            foreach ($name in $definition.properties.parameters.Keys | Where-Object { $definition.properties.parameters[$_].metadata.assignPermissions }) {
                if (-not $reference.parameters.ContainsKey($name)) { "$($reference.policyDefinitionReferenceId) -> $name" }
            }
        }
        @($missing).Count | Should -Be 0 -Because ($missing -join '; ')
    }
}

Describe 'Private endpoints with the group ID namespace' {
    # Azure/Azure-Landing-Zones#4359. Built-ins ed66d4f5 (Event Hubs) and f0fcf93c (Service Bus) link a single zone and match
    # the group ID 'namespace' of any resource type, so they also covered Relay and Notification Hubs. Event Hubs and
    # Service Bus now use MultiZone references with a fixed resource type; Relay and Notification Hubs keep the legacy zone.
    BeforeAll {
        $namespaceSlots = @(
            @{ Reference = 'DINE-Private-DNS-Azure-EventHubNamespace'; ResourceType = 'Microsoft.EventHub/namespaces'; LegacyKey = 'azureEventHubNamespacePrivateDnsZoneId' }
            @{ Reference = 'DINE-Private-DNS-Azure-ServiceBusNamespace'; ResourceType = 'Microsoft.ServiceBus/namespaces'; LegacyKey = 'azureServiceBusNamespacePrivateDnsZoneId' }
            @{ Reference = 'DINE-Private-DNS-Azure-RelayNamespace'; ResourceType = 'Microsoft.Relay/namespaces'; LegacyKey = 'azureServiceBusNamespacePrivateDnsZoneId' }
            @{ Reference = 'DINE-Private-DNS-Azure-NotificationHubsNamespace'; ResourceType = 'Microsoft.NotificationHubs/namespaces'; LegacyKey = 'azureServiceBusNamespacePrivateDnsZoneId' }
        )
    }

    It 'no longer uses the built-ins that match the namespace group ID of any resource type' {
        $builtIns = @('ed66d4f5-8220-45dc-ab4a-20d1749c74e6', 'f0fcf93c-c063-4071-9668-c47474bd3564')
        $used = @($initiative.properties.policyDefinitions | Where-Object { ($_.policyDefinitionId -split '/')[-1] -in $builtIns })
        $used.Count | Should -Be 0 -Because (($used | ForEach-Object { $_.policyDefinitionReferenceId }) -join ', ')
    }

    It 'links the legacy zone for every resource type that uses the namespace group ID, once' {
        $resourceTypes = @($initiative.properties.policyDefinitions |
                Where-Object { $_.parameters.ContainsKey('groupId') -and $_.parameters.groupId.value -eq 'namespace' } |
                ForEach-Object { $_.parameters.resourceType.value } | Sort-Object)
        $resourceTypes | Should -Be @($namespaceSlots | ForEach-Object { $_.ResourceType } | Sort-Object)
        foreach ($slot in $namespaceSlots) {
            $references = Get-Reference $slot.Reference
            $references.Count | Should -Be 1
            $references[0].parameters.resourceType.value | Should -Be $slot.ResourceType
            $references[0].parameters.privateDnsZoneId.value | Should -Match ([regex]::Escape("parameters('$($slot.LegacyKey)')"))
        }
    }

    It 'keeps the legacy zone enabled by default and always passed by the Portal assignment' {
        foreach ($key in 'azureEventHubNamespacePrivateDnsZoneId', 'azureServiceBusNamespacePrivateDnsZoneId') {
            $initiative.properties.parameters.dnsZoneNames.defaultValue[$key] | Should -Be 'privatelink.servicebus.windows.net'
            $assignment.variables.policyParameterMapping[$key] | Should -Be "[concat(variables('baseId'), 'privatelink.servicebus.windows.net')]"
            $assignedParameters[$key].value | Should -Be "[variables('policyParameterMapping').$key]"
        }
    }
}

Describe 'Deploy-Private-DNS-CognitiveServices' {
    It 'matches the account group ID on automatic or manual connections' {
        $cognitive = Get-RepoJson 'src/resources/Microsoft.Authorization/policyDefinitions/Deploy-Private-DNS-CognitiveServices.json'
        $connections = @($cognitive.properties.policyRule.if.allOf | Where-Object { $_.ContainsKey('anyOf') })[0].anyOf
        $connections.Count | Should -Be 2
        for ($i = 0; $i -lt 2; $i++) {
            $property = @('privateLinkServiceConnections', 'manualPrivateLinkServiceConnections')[$i]
            $prefix = "Microsoft.Network/privateEndpoints/$property"
            $connections[$i].count.field | Should -Be "$prefix`[*]"
            $where = $connections[$i].count.where.allOf
            $where[0].field | Should -Be "$prefix`[*].privateLinkServiceId"
            $where[0].contains | Should -Be 'Microsoft.CognitiveServices/accounts'
            $where[1].field | Should -Be "$prefix`[*].groupIds[*]"
            $where[1].equals | Should -Be 'account'
            $connections[$i].greaterOrEquals | Should -Be 1
        }
    }
}

Describe 'Audit-PrivateLinkDnsZones' {
    BeforeAll {
        $definitionZones = @((Get-RepoJson 'src/resources/Microsoft.Authorization/policyDefinitions/Audit-PrivateLinkDnsZones.json').properties.parameters.privateLinkDnsZones.defaultValue)
        $assignmentZones = @((Get-RepoJson 'eslzArm/managementGroupTemplates/policyAssignments/AUDIT-PeDnsZonesPolicyAssignment.json').parameters.privateLinkDnsZones.defaultValue)
    }

    It 'uses the same zone list in the definition and the Corp assignment' {
        ($assignmentZones -join ',') | Should -Be ($definitionZones -join ',')
    }

    It 'audits the OpenAI, AI Services, Cosmos DB for PostgreSQL, Power BI Power Query, Event Hubs and Service Bus partitioned DNS and Static Web Apps partition zones' {
        $expected = @('privatelink.openai.azure.com', 'privatelink.services.ai.azure.com', 'privatelink.postgres.cosmos.azure.com', 'privatelink.prod.powerquery.microsoft.com',
            'privatelink.eventhubs.azure.net', 'privatelink.servicebus.azure.net') +
            @(1..5 | ForEach-Object { "privatelink.$_.azurestaticapps.net" })
        foreach ($zone in $expected) { $definitionZones | Should -Contain $zone }
    }
}