# Deployment pipeline

A GitHub Actions pipeline that lints, previews and deploys the Bicep templates in this repository to an Azure sandbox subscription. It signs in to Azure with OpenID Connect (OIDC), so no credential is stored anywhere, and every deployment waits for a manual approval.

All names, IDs and addresses in this document are placeholders.

## How it works

```mermaid
flowchart LR
    PR["Pull request"] --> Lint["Lint (bicep lint)"]
    Manual["Manual run<br/>mode: whatif or deploy"] --> Lint
    Lint -->|"manual runs only"| Gate{"Environment gate<br/>reviewer approval, main only"}
    Gate --> Login["Azure login (OIDC)"]
    Login --> Validate["Validate"]
    Validate --> WhatIf["What-if"]
    WhatIf --> Deploy["Deploy<br/>only when mode = deploy"]
```

1. A pull request that touches a deployment lints it. It never logs in to Azure and never asks for approval.
2. A manual run lints first, then pauses at the `sandbox` environment until a reviewer approves.
3. After approval the job logs in with a short-lived OIDC token, validates the template against Azure, shows a what-if preview, and applies the change only when `mode` is `deploy`.

## Workflows

| File | Purpose |
| --- | --- |
| `.github/workflows/deploy-bicep.yaml` | Reusable workflow. Holds all the logic: lint, login, validate, what-if, deploy. |
| `.github/workflows/sql-server-vm.yaml` | Caller for the SQL Server VM deployment. |
| `.github/workflows/network-baseline.yaml` | Caller for the network baseline deployment. |

Each caller is about 30 lines. It holds only what is specific to its deployment: the path filter, the template path, the parameters and the manual inputs. The shared logic lives once, in the reusable workflow.

## Triggers

| Event | What runs |
| --- | --- |
| Pull request touching the deployment's folder, `bicep/Modules/**`, or the workflow files | Lint only |
| Manual run, `mode` = `whatif` (default) | Lint, approval, validate, what-if |
| Manual run, `mode` = `deploy` | Lint, approval, validate, what-if, deploy |

- **Path filters** keep one repository with many deployments safe. A change under one deployment's folder runs only that deployment's workflow. A change under `bicep/Modules/**` lints every deployment, because they share that code.
- **There is no push trigger on purpose.** A merge to `main` does not deploy anything. Deployments are started by a person, so a README edit or a refactor can never create billable resources.

## Security model

- **OIDC, no stored credentials.** The workflow requests a short-lived token from GitHub and exchanges it for an Azure access token. There is no client secret or certificate to leak or rotate. The only values stored in GitHub are identifiers (client ID, tenant ID, subscription ID).
- **The trust is scoped to one environment.** The Entra federated credential only accepts tokens whose subject names this repository and the `sandbox` environment. A workflow run that does not go through that environment cannot sign in.
- **The environment is gated.** `sandbox` requires a reviewer's approval and only allows runs from `main`. A job cannot read the environment's secrets until it is approved.
- **Two narrow roles.** The pipeline identity has a custom role that can only create, validate and read deployments at subscription scope, plus Contributor on one resource group. It cannot create other resource groups, assign roles or touch anything outside that group.
- **Least-privilege tokens.** Workflows declare `permissions: {}` and grant each job only what it needs, and the repository default for the GitHub token is read-only.
- **Public-repository hardening.** Workflow runs from outside contributors need approval. Pull request runs never log in to Azure and never see secrets.
- **Third-party actions are pinned to commit SHAs.** Each `uses:` reference is a full commit SHA, so a moved or hijacked tag cannot change what runs. Dependabot opens a weekly pull request to bump them, and a repository setting rejects any workflow that references an action by tag.
- **Secrets stay out of the repo.** Sensitive template parameters are `@secure()`. The pipeline fills them from an environment secret at run time.

## One-time setup

Run these once per subscription and repository. Replace every `<placeholder>`.

**1. Create the identity** (creates a new app registration and service principal; no secret is created):

```powershell
$app = az ad app create --display-name "<app-name>" | ConvertFrom-Json
az ad sp create --id $app.appId
```

**2. Add the federated credential.** This creates the trust rule. The subject must match exactly:

| Repository created | Subject |
| --- | --- |
| After July 15, 2026 (immutable format) | `repo:<owner>@<owner-id>/<repo>@<repo-id>:environment:<environment>` |
| Before that date (classic format) | `repo:<owner>/<repo>:environment:<environment>` |

The owner and repository IDs are the `owner.id` and `id` fields returned by `https://api.github.com/repos/<owner>/<repo>`.

```powershell
$cred = @{
    name      = '<credential-name>'
    issuer    = 'https://token.actions.githubusercontent.com'
    subject   = '<subject>'
    audiences = @('api://AzureADTokenExchange')
} | ConvertTo-Json

$path = Join-Path $env:TEMP 'fedcred.json'
$cred | Set-Content -Path $path -Encoding utf8
az ad app federated-credential create --id <app-id> --parameters "@$path"
Remove-Item $path   # deletes only the temporary file
```

**3. Create the custom deployment role** (creates a role definition; changes no existing access):

```powershell
$role = @{
    Name             = 'Sub-Scope Deployment Operator'
    IsCustom         = $true
    Description      = 'Create, validate, what-if and read ARM deployments at subscription scope. No resource permissions.'
    Actions          = @('Microsoft.Resources/deployments/*')
    NotActions       = @()
    AssignableScopes = @('/subscriptions/<subscription-id>')
} | ConvertTo-Json

$path = Join-Path $env:TEMP 'deployrole.json'
$role | Set-Content -Path $path -Encoding utf8
az role definition create --role-definition "@$path"
Remove-Item $path   # deletes only the temporary file
```

**4. Assign the roles** (grants access):

```powershell
az role assignment create `
    --assignee-object-id <service-principal-object-id> `
    --assignee-principal-type ServicePrincipal `
    --role "Sub-Scope Deployment Operator" `
    --scope "/subscriptions/<subscription-id>"

az role assignment create `
    --assignee-object-id <service-principal-object-id> `
    --assignee-principal-type ServicePrincipal `
    --role Contributor `
    --scope "/subscriptions/<subscription-id>/resourceGroups/<resource-group>"
```

The service principal's object ID is the `id` returned by `az ad sp create`, not the app ID.

**5. Register resource providers.** A new subscription may not have the providers a template needs. The pipeline identity cannot register them, so the subscription owner does it once (enables a provider; creates no resources):

```powershell
az provider register --namespace Microsoft.Network --wait
```

Repeat for each provider a deployment uses, for example `Microsoft.Compute` and `Microsoft.SqlVirtualMachine` for the SQL Server VM.

**6. Configure GitHub.**

- Create an environment named `<environment>` with a required reviewer, and restrict deployment branches to `main`.
- Add these environment secrets: `AZURE_CLIENT_ID` (the app ID), `AZURE_TENANT_ID` and `AZURE_SUBSCRIPTION_ID`. Add one more secret per deployment that has a `@secure()` parameter, named for that deployment.
- Under Settings, Actions, General: require approval for all outside contributors, set the default token to read-only, and limit allowed actions to those created by GitHub plus `azure/login`.

## Running a deployment

1. Open **Actions**, choose the deployment's workflow, and click **Run workflow** on `main`.
2. Pick `whatif` first and approve the `sandbox` prompt. Read the what-if output: check for unexpected deletes or modifies.
3. If it looks right, run again with `deploy`.

## Adding a deployment

1. Create `bicep/Deployments/<name>/main.bicep` with a README, reusing modules from `bicep/Modules` where possible.
2. Copy an existing caller to `.github/workflows/<name>.yaml` and change the path filters, `template-path`, `deployment-name` and `parameters-json`.
3. Set `resourceGroupName` in `parameters-json` to a group the pipeline identity can write to, or grant it Contributor on the new group.
4. If the template has a `@secure()` parameter, add an environment secret for it and set `secure-param-name` and `secure-secret-name` in the caller.
5. Keep `secrets: inherit` and the job-level `permissions` block in the caller. Both are required

## Design notes and limitations

- **A template's resource group tags replace the group's whole tag set.** Deployments that share a group must carry the same tags, or each run overwrites the other's.
- **No teardown workflow.** The resource group is shared, so it cannot simply be deleted. Deployment stacks are the planned approach.
- **The SQL Server VM** passes lint and validation in this pipeline. The sandbox subscription has no vCPU quota for its VM family, so its what-if stops there and it is not deployed from this pipeline. The template was deployed and verified manually in a separate subscription.

