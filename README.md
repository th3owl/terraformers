# Private S3 website with CloudFront

This Terraform root serves a static site from a private S3 bucket through
CloudFront. The bucket blocks public access; CloudFront Origin Access Control
(OAC) signs requests, and the bucket policy allows reads from this distribution
only.

## Infrastructure controls

- S3 Block Public Access and bucket-owner-enforced object ownership.
- S3 versioning and default SSE-S3 encryption.
- CloudFront HTTPS redirect, TLS 1.2 minimum, compression, and security headers.
- CloudFront custom error handling for missing pages.
- Terraform `prevent_destroy` protection on the bucket and distribution; S3
  `force_destroy` is disabled.
- AWS provider default tags and validated inputs.

Terraform tracks all files under `build/`. Removing a file from that directory
removes its managed S3 object on a later apply. Versioning keeps prior versions;
configure a noncurrent-version lifecycle policy after choosing a retention
period.

## GitHub workflows

`terraform.yml` runs on pull requests and pushes to `main`. It checks formatting
and validates the Terraform configuration without AWS credentials.

`deploy.yml` is manually started from the GitHub Actions tab on `main`. It:

1. Uses GitHub OIDC to assume an AWS plan role and creates a Terraform plan.
2. Publishes the text and binary plan as a short-lived artifact for review.
3. Waits at the protected `production` GitHub environment.
4. After approval, assumes a separate AWS apply role and applies that exact
   saved plan.

The pipeline does not run `apply` on every push or merge. Configure the
`production` environment in GitHub with at least one required reviewer before
using the deploy workflow. Do not approve the job until you have reviewed
`tfplan.txt` in the workflow artifact.

### Prerequisites for CI/CD

1. Put this directory in a GitHub repository and commit the Terraform files and
   `.terraform.lock.hcl`. Never commit state, AWS credentials, `terraform.tfvars`,
   or `backend.hcl`.
2. Create a dedicated, encrypted, versioned S3 state bucket in the supported
   project region. Keep it separate from the website bucket and protect it from
   accidental deletion. The state key used here is
   `p1-s3-ai/production/terraform.tfstate`; S3 lock files are enabled.
3. Migrate the existing local state to that backend before running the GitHub
   deploy workflow. From this directory, configure `backend.hcl` from the
   example, then run `terraform init -migrate-state -backend-config=backend.hcl`
   and follow Terraform's prompts. This prevents CI from treating already
   created AWS resources as new resources.
4. Configure AWS IAM OIDC trust for this exact GitHub repository and branch.
   Create a plan role that can read the managed resources and access/lock the
   Terraform state, plus a separate apply role with the required deployment
   permissions. Restrict the apply role trust to the `production` GitHub
   environment. Do not use long-lived AWS access keys in GitHub.
5. Add these **repository variables** under GitHub repository Settings → Secrets
   and variables → Actions → Variables:

   - `AWS_REGION`: the same region configured in `production.tfvars`.
   - `TF_STATE_BUCKET`: the separately bootstrapped state bucket name.
   - `TF_STATE_REGION`: the state bucket region.
   - `TF_PLAN_ROLE_ARN`: the GitHub OIDC plan role ARN.
   - `TF_APPLY_ROLE_ARN`: the GitHub OIDC apply role ARN.

6. Protect the `production` GitHub environment with required reviewers. Test
   the workflow first with a non-production AWS account or a disposable stack.

The plan artifact is temporary and may contain infrastructure details. Limit
access to the GitHub repository and workflow runs.

## Local workflow

For local work, use Terraform 1.10 or later and approved AWS credentials:

```sh
cp terraform.tfvars.example terraform.tfvars
cp backend.hcl.example backend.hcl
# Edit backend.hcl to point to your separately bootstrapped state bucket.
terraform init -backend-config=backend.hcl
terraform fmt -recursive
terraform validate
terraform plan -var-file=production.tfvars -out=tfplan
terraform apply tfplan
terraform output website_url
```

Review plans before applying. CloudFront can take several minutes to deploy.
The cache policy uses AWS's managed CachingOptimized policy; plan an
invalidation when an update needs to bypass cached objects.

`production.tfvars` is tracked and contains only non-secret production values.
Change it through a reviewed Git commit so local and GitHub plans use the same
settings. Keep `terraform.tfvars`, `.env`, and credentials ignored. Terraform
does not automatically load `.env`; provide any future secret Terraform inputs
locally through exported `TF_VAR_<name>` environment variables, and use GitHub
Actions Secrets with explicit workflow mapping for CI/CD. The AWS deployment
workflow uses OIDC rather than stored AWS access keys.

## Decommissioning

The bucket and distribution have `prevent_destroy` safeguards, and
`force_destroy` is disabled. For a reviewed teardown, remove those safeguards
and deliberately empty every S3 object version and delete marker before
destroying the stack. Keep the separate state bucket unless you are also
decommissioning the Terraform backend.
