# Naming and tagging standard

## Concept

The platform team wants every resource in the company to follow one naming standard and carry the same base tags. Today each team improvises: the cloud bill has lines for `Payments Portal`, `payments-portal` and `paymentsportal`, nobody can tell which bucket belongs to staging, and a load balancer deploy failed last week because its name was 34 characters long (AWS allows 32).

The usual answer is a **naming module**: a configuration with no resources of its own that takes a few inputs and returns names and tags for everyone else to use. Cloud Posse's `terraform-null-label` is a widely used public one. A team calls it once and uses the results everywhere:

```hcl
module "label" {
  source      = "../modules/label"
  org         = "acme"
  project     = "Payments Portal"
  environment = "prod"
  component   = "api"
}

resource "aws_s3_bucket" "uploads" {
  bucket = module.label.names["bucket"]
  tags   = module.label.tags_by_kind["bucket"]
}
```

You will write that module as a root configuration, so the tests can call it directly. Here are its design choices, and why each one is made.

**Normalise what people type; reject what cannot be fixed.** People write `Payments Portal`; most cloud names allow only lowercase letters, digits and hyphens. Rather than make every team remember that, the module lowercases the text and turns everything else into hyphens. `replace` treats a pattern between slashes as a regular expression, and `trim` removes characters from both ends:

```hcl
replace("too   many   spaces", "/ +/", " ")   # "too many spaces": a run of spaces becomes one
trim("--edge--", "-")                         # "edge"
```

An environment called `prd`, though, cannot be fixed by normalising: it would quietly become a fourth environment that no policy knows about. Validate the things that must be exactly right, so the mistake is reported at `plan` in the caller's terminal instead of at apply time in someone else's dashboard.

**Truncate last, then tidy.** `substr(s, offset, length)` keeps part of a string (`substr("terraform", 0, 5)` is `"terra"`). If the cut lands just after a hyphen, the name ends in `-`, which many clouds reject, so tidy after cutting. The order of the parts decides what a cut throws away: putting the environment right after the organisation keeps `prod` and `dev` apart even in a short name.

**Protected tags.** Teams may add tags (a cost centre, an owner), but must not override the standard ones: an `Environment = dev` tag on a production bucket would break the cost report and any access policy that keys on it. `merge` keeps the value from the **last** map that has a key, so the order of its arguments is the policy:

```hcl
merge({ size = "small", colour = "red" }, { colour = "blue" })   # { colour = "blue", size = "small" }
```

**Tag values are normalised too**, so a cost report groups `Payments Portal` and `payments portal` under one value. And AWS consoles show a resource's `Name` tag, so each kind of resource gets tags that include its own name.

## Your task

The four required inputs get their values from `terraform.tfvars` in your exercise folder. In `main.tf`:

1. `org`: `string`, required, for example `"Acme"`. Validation: 2 to 10 letters or digits.
2. `project`: `string`, required, for example `"Payments Portal"`. Validation: starts with a letter, then only letters, digits, spaces, hyphens and underscores, at most 40 characters in all.
3. `environment`: `string`, required. Validation: exactly `"dev"`, `"staging"` or `"prod"`.
4. `component`: `string`, required, for example `"API"`. Validation: the same rule as `project`, but at most 20 characters.
5. `extra_tags`: `map(string)`, default `{}`. Validation: no key starts with `aws:` in any letter case (`AWS:CreatedBy` is rejected too; AWS reserves the prefix).
6. `resource_kinds`: `set(string)`, default `["bucket", "queue", "role"]`; and `max_prefix_length`: `number`, default `32`.
7. In locals, normalise `org`, `project` and `component`: lowercase, every run of characters other than `a`-`z` and `0`-`9` becomes **one** hyphen, and no hyphen at the start or end. `"Data__Lake  2"` becomes `"data-lake-2"`.
8. Output `name_prefix`: `<org>-<environment>-<project>-<component>` from the normalised parts, cut to at most `max_prefix_length` characters, with no trailing hyphen. With the values in `terraform.tfvars` it is `"acme-prod-payments-portal-api"`; with `max_prefix_length = 19` it is `"acme-prod-payments"`.
9. Output `names`: a map from each resource kind to `<name_prefix>-<kind>`, for example `{ bucket = "acme-prod-payments-portal-api-bucket", queue = "acme-prod-payments-portal-api-queue", ... }`.
10. Output `tags`: a `map(string)` with every extra tag plus five standard tags, which win over extra tags with the same key: `Org`, `Project` and `Component` with the normalised values (`"acme"`, `"payments-portal"`, `"api"`), `Environment` with the environment, and `ManagedBy = "terraform"`.
11. Output `tags_by_kind`: a map from each resource kind to `tags` plus `Name` set to that kind's name, for example `{ bucket = { Component = "api", ..., Name = "acme-prod-payments-portal-api-bucket", ... } }`.

## Try it

Press **Run**, then try other values in `terraform.tfvars`: a project name with extra spaces and underscores, `max_prefix_length = 19`, a `ManagedBy = "console"` extra tag, `environment = "prd"`. In `terraform console`, compare `substr(local.full_prefix, 0, 19)` (or whatever you named your local) with your `name_prefix`.

Real naming modules go one step further: when a name is cut, they append a few characters of a hash of the full name (`substr(md5(full), 0, 4)`), so two long names that share a beginning still come out different.
