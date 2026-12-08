# Static site generator

## Concept

The platform team's handbook is a handful of pages that change with the infrastructure, so they want it in the same repository, reviewed in the same pull requests, and built by the same tool. The pages live in `terraform.tfvars`; Terraform renders each one through a template, writes an index and a sitemap, and in production uploads the lot to a bucket behind a CDN:

```hcl
resource "aws_s3_object" "page" {
  for_each = local.published

  bucket       = aws_s3_bucket.site.id
  key          = "${each.key}.html"
  content      = templatefile("${path.module}/templates/page.html.tftpl", { title = each.value.title, body = each.value.body })
  content_type = "text/html"
}
```

Here the files go to a local folder instead, with `local_file` from the `hashicorp/local` provider. The same pattern writes configuration for other tools: an Ansible inventory, an nginx config, a Prometheus targets file.

The design choices:

**Templates in files, not in strings.** `templatefile(path, vars)` renders a file with `${...}` interpolation and `%{ for }` and `%{ if }` directives. Someone can edit the HTML without touching HCL, and a template sees only the variables it is given. A `~` next to a directive trims the line break beside it:

```
%{ for host in hosts ~}
${host.name} ansible_host=${host.ip}
%{ endfor ~}
```

**Files as managed resources.** `local_file` records each file in state like any other resource. Take a page out of the map and the next apply deletes its file: unlike a script that only ever writes, the folder always matches the configuration. Paths start from `path.module`, the folder of the configuration, so they do not depend on where Terraform is run from.

**A stable order.** A `for` over a map visits its keys in order, so an index built from a map never shuffles between runs. Ordering by something else needs a sort key, and `sort()` compares strings character by character: `"10"` comes before `"9"`. Pad numbers to the same width first:

```hcl
format("%05d", 42)                                                   # "00042"
sort([for r in var.releases : format("%05d-%s", r.build, r.name)])   # by build number, then name
values({ b = "second", a = "first" })                                # ["first", "second"]: in key order
```

**Validate names that become file names.** A page called `index` would fight the generated index for one file; the validation says so before anything is written.

## Your task

The templates are in `templates/`: `page.html.tftpl` uses `site_title`, `title` and `body`; `index.html.tftpl` uses `site_title` and `pages`, a list of objects with `slug` and `title`; `sitemap.xml.tftpl` uses `urls`, a list of strings. In `main.tf`:

1. Require the `hashicorp/local` provider, version `"~> 2.5"`, in a `terraform` block.
2. Add a validation to `base_url` (declared in the starter, like `site_title`): it starts with `https://` and does not end with `/`.
3. Declare `pages`: a map keyed by slug (the file name without `.html`) of objects with `title` and `body` (strings), `weight` (optional `number`, default `100`) and `draft` (optional `bool`, default `false`). Validations: every slug uses only lowercase letters, digits and hyphens and is not `"index"`; every weight is a whole number from 0 to 999.
4. The published pages are those that are not drafts. Output `page_order`: their slugs ordered by weight, and by slug when weights are equal. With the tfvars in your folder: `["getting-started", "deploys", "on-call", "faq"]`.
5. Resource `local_file.page`: one per published page, keyed by slug, at `"${path.module}/site/<slug>.html"`, rendered from `page.html.tftpl`.
6. Resource `local_file.index`: `site/index.html`, rendered from `index.html.tftpl` with `pages` in page order.
7. Resource `local_file.sitemap`: `site/sitemap.xml`, rendered from `sitemap.xml.tftpl` with `urls`: `"<base_url>/"` first, then `"<base_url>/<slug>.html"` for each page in page order.
8. Output `files`: the names of every file written under `site/`, sorted: `["deploys.html", "faq.html", "getting-started.html", "index.html", "on-call.html", "sitemap.xml"]`.
9. Output `page_count`: the number of published pages (4 with the tfvars).

## Try it

Press **Run** and open `site/index.html` in a browser. Give `faq` a weight of 5 and Run again: the plan replaces the index and the sitemap and leaves the pages alone. Delete a page from `terraform.tfvars` and the plan deletes its file. `terraform state show 'local_file.page["faq"]'` shows what Terraform remembers about one file.

## Where to go next

You can now read and write the Terraform most teams use every day. What to learn next, roughly in the order you will need it:

1. **A real cloud provider and its authentication.** Pick the cloud you work with (AWS, Azure or Google Cloud) and learn how its provider finds credentials: environment variables, SSO profiles, and short-lived OIDC tokens in CI. Credentials never go in `.tf` files.
2. **Remote state with locking.** A shared backend (S3 with `use_lockfile`, Azure Storage, Google Cloud Storage, or HCP Terraform) gives a team one state, stops two applies running at once, and keeps state, which can hold secrets, off laptops.
3. **A team workflow.** Plan on every pull request and apply from CI after review, never from a laptop: HCP Terraform, Atlantis, or a GitHub Actions or GitLab pipeline.
4. **Testing beyond this dojo.** `terraform test` with `mock_provider` and `override_resource` tests modules against fake providers in seconds; Terratest (Go) deploys real infrastructure, checks it and destroys it.
5. **Static analysis and policy.** tflint catches provider-specific mistakes, Checkov or Trivy flag insecure settings (public buckets, open security groups), and OPA (with conftest) or Sentinel enforce your own rules on plans.
6. **Publishing and versioning modules.** Shared modules get their own repository or registry entry (public, or private in HCP Terraform), releases tagged with semantic versions, and callers that pin them: `version = "~> 2.1"`.
7. **Drift.** Someone will change something by hand. `terraform plan -refresh-only` shows what changed outside Terraform, and a scheduled plan catches it early.
8. **Importing existing estates.** `import` blocks (with `for_each` for many at once) and `terraform plan -generate-config-out=generated.tf` bring hand-built resources under management in bulk.
9. **Secrets without state.** Ephemeral resources and variables (Terraform 1.10) and write-only arguments (1.11) pass passwords and tokens to providers without storing them in state or plan files.
10. **Provider-defined functions.** Since 1.8 providers can ship their own functions, such as `provider::aws::arn_parse(...)`; your provider's documentation lists them.
11. **Composition at scale.** When one root configuration per environment becomes dozens, Terraform Stacks (in HCP Terraform) or Terragrunt orchestrate many configurations and pass values between them.
12. **OpenTofu.** The open-source fork of Terraform, under the Linux Foundation: mostly compatible, with extras such as state encryption. Know which of the two your team runs.

The documentation and tutorials at developer.hashicorp.com/terraform cover every one of these, and its language reference is the place to check any detail from this dojo.
