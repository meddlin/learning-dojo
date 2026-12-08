# String functions

## Concept

Infrastructure is full of names with rules attached. S3 bucket names must be lower case, DNS labels allow only letters, digits and hyphens, Azure storage accounts allow at most 24 characters and no hyphens at all. People, meanwhile, type project names like `Customer Portal (Beta)`. Terraform's built-in **functions** bridge the gap.

A function call is `name(argument, ...)`. You cannot define functions of your own in the Terraform language, but there are more than a hundred built in, and you can try any of them in `terraform console`.

**Case and cleanup**

```hcl
lower("EU-West-1")              # "eu-west-1"
upper("prod")                   # "PROD"
trimspace("  10.0.0.1\n")       # "10.0.0.1"   (spaces, tabs and newlines at both ends)
trim("__cache__", "_")          # "cache"      (any of the given characters, at both ends)
trimprefix("v1.4.2", "v")       # "1.4.2"
```

**Replacing text.** `replace(string, search, replacement)` replaces every occurrence. When `search` is wrapped in slashes, it is a **regular expression**:

```hcl
replace("eu-west-1", "-", "")                # "euwest1"
replace("Order Service", "/[^A-Za-z]/", "")  # "OrderService"
replace("a   b    c", "/ +/", " ")           # "a b c"  (+ means "one or more")
```

In a regular expression, `[abc]` matches one of the listed characters, `[^abc]` matches any character *except* those, `[a-z0-9]` is a range, and `+` after something means "one or more of it in a row".

**Splitting and joining** turn a string into a list and back:

```hcl
split(",", "web,api,worker")          # ["web", "api", "worker"]
split("/", "eu-west-1/prod/api")[1]   # "prod"
join(" ", ["search", "example.com"])  # "search example.com"
```

**Formatting.** `format` fills placeholders in a pattern: `%s` takes a string, `%d` a whole number, and `%03d` pads a number with zeros to three digits. `formatlist` does the same for every element of a list:

```hcl
format("%s-%03d", "ticket", 42)               # "ticket-042"
formatlist("https://%s", ["a.com", "b.com"])  # ["https://a.com", "https://b.com"]
```

**Pieces and questions**

```hcl
substr("eu-west-1", 0, 2)               # "eu"  (offset 0, at most 2 characters)
length("eu-west-1")                     # 9     (characters, for a string)
startswith("arn:aws:iam::123", "arn:")  # true
endswith("backup.tar.gz", ".gz")        # true
strcontains("t3.micro", "micro")        # true
```

Put together, they enforce naming rules in real configurations. An S3 bucket name must be lower case and at most 63 characters:

```hcl
resource "aws_s3_bucket" "assets" {
  bucket = substr(lower("${var.team}-${var.app}-assets"), 0, 63)
}
```

## Your task

`main.tf` declares five variables for you:

| Variable | Type | Default |
| --- | --- | --- |
| `project_name` | `string` | `"Customer Portal (Beta)"` |
| `environment` | `string` | `"prod"` |
| `instance_number` | `number` | `3` |
| `image` | `string` | `"registry.internal/payments/api:1.4.2"` |
| `dns_servers` | `string` | `"10.0.0.2, 10.0.0.3"` (comma-separated, as it might arrive in an environment variable) |

Add this to `main.tf`:

1. A `validation` block on `project_name` that rejects a name that is empty or only spaces (`""`, `"   "`).
2. Output `slug`: a DNS-safe version of `project_name`. Lower case, every run of characters that are not `a`-`z` or `0`-`9` replaced by a single `-`, and no `-` at either end. `"Customer Portal (Beta)"` gives `"customer-portal-beta"`; `"  ACME  Billing--API v2! "` gives `"acme-billing-api-v2"`. (A `locals` block for the slug saves repeating it.)
3. Output `env_prefix`: the slug in upper case with `-` replaced by `_`, for naming environment variables: `"CUSTOMER_PORTAL_BETA"`.
4. Output `instance_name`: `<slug>-<environment>-<number>`, with the number padded to two digits: `"customer-portal-beta-prod-03"`.
5. Output `storage_account_name`: `st` followed by the slug without hyphens, cut to at most 24 characters. The default gives `"stcustomerportalbeta"`; `"Global Payments Reconciliation Service"` gives `"stglobalpaymentsreconcil"`.
6. Output `image_tag`: the part of `image` after the `:`, for example `"1.4.2"`.
7. Output `trusted_image` (bool): `true` only when `image` starts with `registry.internal/` **and** does not end with `:latest`. The default gives `true`; `"registry.internal/payments/api:latest"` and `"docker.io/library/nginx:1.27"` give `false`.
8. Output `resolv_conf`: one `nameserver <ip>` line per DNS server, joined with newlines (`\n`), with no spaces around the addresses and no newline at the end. The default gives `"nameserver 10.0.0.2\nnameserver 10.0.0.3"`.

## Try it

Press **Run** and read the outputs, then try `terraform apply -var 'project_name=  My  NEW app!!'` in a terminal in the exercise folder.

`terraform console` is the best way to build a long expression: try the inner call first (`lower(var.project_name)`), then wrap it step by step. Also try `split(":", var.image)`, `format("%05.1f", 3.14159)` and `title("customer portal")`.
