# Terraform: the dojo path, and what comes after it

The Terraform dojo takes someone who has never written Terraform to the point where they can read and write real configurations with confidence: they know the language, design `for_each`-based resources and modules, refactor without destroying anything, import what already exists, and keep secrets and environments under control. This page lists what each track covers and, more importantly, what to learn next.

Everything in the dojo runs locally with `terraform test`. That keeps the feedback loop fast and free, but it means the cloud-specific half of the job (authentication, provider quirks, real costs and real outages) is still ahead. The roadmap below is ordered by how much each item matters for a working engineer.

## The path in the dojo

| Track | You can now... |
| --- | --- |
| **Terraform Basics** (8) | write HCL; declare outputs, typed variables and locals; create resources and explain a plan (create, update in place, replace); make resources optional; validate input before anything changes. |
| **Expressions & Functions** (8) | shape data with string and collection functions, `for` expressions and splats; do CIDR math; render templates and JSON/YAML; use `optional()` attributes; drive configuration from data files. |
| **Resources & Providers** (8) | use `count` and (preferably) `for_each` with stable keys; apply lifecycle rules; guard assumptions with pre- and postconditions; read data sources; pin provider versions; generate nested blocks with `dynamic`. |
| **Modules** (5) | call, compose and write modules with a clean interface; use `for_each` on modules; refactor with `moved` blocks without replacing anything. |
| **State & Operations** (5) | read another team's outputs; bring existing objects under management with `import` blocks; handle sensitive values (and know their limits); structure environments; add continuous `check` blocks. |
| **Projects** (5) | combine all of it: a naming and tagging standard, a subnet planner, flattened firewall rules, a service platform built from a module, and a generated site. |

## What to learn next

### 1. A real cloud provider

Pick the cloud you use at work (AWS, Azure or Google Cloud) and rebuild a small project there: a network, a VM or container service, a database, DNS. Learn how its provider authenticates (environment credentials, SSO profiles, workload identity in CI; never keys in code), what its resources' arguments really mean, and how to read the provider's documentation on the [Terraform Registry](https://registry.terraform.io). Expect "eventual consistency" errors and resources that cannot be updated in place: this is where plan-reading skills pay off.

### 2. Remote state, locking and access

Move state off your laptop: an S3 bucket (with native lock files), Azure Storage, Google Cloud Storage or HCP Terraform. Understand who can read state (it contains secrets), how locking prevents two applies at once, how to split state so one mistake cannot reach everything, and how to recover with `terraform state` commands and state versioning.

### 3. A team workflow

Run `plan` on every pull request and `apply` only from CI after review, using HCP Terraform, Atlantis, Spacelift or a GitHub Actions/GitLab pipeline. Learn to read plans in review, to keep applies small, and to handle a failed apply halfway through.

### 4. Testing beyond the dojo

You already know `terraform test`. Go further with mock providers and `override_resource` (unit-test modules for real clouds without credentials), integration tests that create real infrastructure in a sandbox account, and Terratest when tests need to probe the result (call an endpoint, SSH in).

### 5. Static analysis and policy

Add `terraform fmt -check` and `terraform validate` to CI, then `tflint` (with the ruleset for your cloud) for mistakes Terraform accepts, and a security scanner such as Checkov or Trivy. For organisation rules ("every bucket is encrypted", "no public IPs in production"), learn a policy engine: OPA/Conftest, or Sentinel on HCP Terraform.

### 6. Publishing and versioning modules

Turn your best modules into versioned packages: one module per repository (or a monorepo with tags), semantic versioning, a CHANGELOG, `examples/` and tests, published to a private registry. Pin versions in callers and upgrade deliberately.

### 7. Drift, refresh and day-2 operations

Things change outside Terraform. Learn `terraform plan -refresh-only`, scheduled drift detection, when to `ignore_changes` and when to fix the process instead, and how to roll back (revert the code and apply; there is no undo button).

### 8. Importing an existing estate

Real teams rarely start from nothing. Practise bulk imports with `import` blocks and `terraform plan -generate-config-out`, then clean the generated code into modules. Know your cloud's export tools, and plan the cut-over so nobody edits the resources by hand meanwhile.

### 9. Secrets done properly

`sensitive` only hides values from output; they are still in state. Learn ephemeral resources and write-only arguments (Terraform 1.10 and 1.11) so secrets never reach state, and integrate a secret manager (Vault, AWS Secrets Manager, Azure Key Vault) instead of passing secrets in variables.

### 10. The rest of the language

Provider-defined functions (`provider::<name>::<function>`), `removed` blocks, `import` with `for_each`, cross-variable validation, `terraform_data` with provisioners as a last resort, and the JSON configuration syntax for generated code. Read the [language documentation](https://developer.hashicorp.com/terraform/language) end to end once; it is shorter than it looks.

### 11. Composition at scale

When one root module per environment stops scaling, look at Terraform Stacks (HCP Terraform), Terragrunt, or a thin wrapper of your own that generates backends and variables. Learn the trade-offs before adopting one: each adds a layer your team must understand.

### 12. OpenTofu

OpenTofu is the open-source fork of Terraform (MPL licence, Linux Foundation). It is largely compatible and adds features of its own, such as client-side state encryption. Know the differences if your organisation's licence policy or tooling points that way.

## Where to read

- [Terraform documentation](https://developer.hashicorp.com/terraform/docs) and [tutorials](https://developer.hashicorp.com/terraform/tutorials)
- The [Terraform Registry](https://registry.terraform.io) for provider and module documentation
- [HashiCorp's style guide](https://developer.hashicorp.com/terraform/language/style) for naming, file layout and module structure
