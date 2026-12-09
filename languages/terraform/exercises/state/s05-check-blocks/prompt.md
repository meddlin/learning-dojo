# Check blocks

## Concept

Variable validations and preconditions protect one apply: when they fail, nothing changes. Some questions are different. Is the website answering? Does the certificate expire this month? Is the version that is actually running the one we deployed? You want the answer every time Terraform runs, but a "no" should not stop you from applying, least of all the fix.

A **`check` block** (Terraform 1.5 and later) asks such a question. It holds one or more `assert` blocks and may hold one **scoped data source**:

```hcl
check "website_up" {
  data "http" "home" {
    url = "https://${aws_lb.web.dns_name}/healthz"
  }

  assert {
    condition     = data.http.home.status_code == 200
    error_message = "${data.http.home.url} answered HTTP ${data.http.home.status_code}."
  }
}
```

- Checks run at the end of every `plan` and `apply` (and HCP Terraform can run them on a schedule, as health assessments).
- A failed assert is a **warning**. The plan or apply carries on and completes.
- The scoped data source can only be used inside its check. If reading it fails (the site is down, a file is missing), that too is reported as a failed check, not as an error. The same data source at the top level would stop every plan until the site came back.

```
Warning: Check block assertion failed

  on main.tf line 8, in check "website_up":
   8:     condition     = data.http.home.status_code == 200
    ├────────────────
    │ data.http.home.status_code is 503

https://web-1234.eu-west-1.elb.amazonaws.com/healthz answered HTTP 503.
```

A check needs no data source when the values are already at hand, which makes it a soft policy: a rule people should hear about without being blocked by it.

```hcl
check "backups_kept_long_enough" {
  assert {
    condition     = aws_db_instance.orders.backup_retention_period >= 7
    error_message = "orders keeps backups for ${aws_db_instance.orders.backup_retention_period} days; the policy asks for 7."
  }
}
```

Three ways to state a rule, side by side:

| | Variable validation | Precondition / postcondition | Check |
| --- | --- | --- | --- |
| Written in | a `variable` block | the `lifecycle` block of a resource or data source, or an `output` block (preconditions only) | its own top-level block |
| Runs | while variables are read, before anything is planned | when that object is planned or applied | at the end of every plan and apply |
| When it fails | error: nothing is planned | error: the plan or apply stops at that object | warning: the plan or apply carries on |
| Use it for | rejecting bad input | assumptions an object relies on and guarantees it makes | ongoing health, drift, soft policies |

In `terraform test`, a failed check fails the run block like any error, unless the run lists it as expected: `expect_failures = [check.website_up]`.

## Your task

The starter deploys a service (`terraform_data.service`) from four variables: `service_name` (default `"shop"`), `app_version` (default `"1.4.2"`), `environment` (default `"dev"`) and `replicas` (default `2`). Each service publishes a health report, `health/<service_name>.json`, a stand-in for a `/health` URL:

```json
{
  "service": "shop",
  "status": "ok",
  "version": "1.4.2"
}
```

Your exercise folder has reports for `shop` (healthy) and `search` (`"status": "degraded"`). There is no report for `billing`.

In `main.tf`, add two checks:

1. `check "service_health"`, with a scoped `data "local_file"` that reads `health/<service_name>.json` (build the path from `path.module`), and two asserts:
   - the report's `status` is `"ok"`;
   - the report's `version` is `var.app_version`: the version running is the one deployed.
2. `check "prod_redundancy"`: when `environment` is `"prod"`, `replicas` is at least 2. Any number is fine elsewhere.

Write error messages that say what is wrong, with the values involved: for example `search reports status "degraded", not "ok".`

## Try it

Press **Run**: no warnings. Then, in a terminal in the exercise folder:

- `terraform apply -var service_name=search`: the apply completes, with a warning from `service_health`;
- `terraform apply -var service_name=billing`: no report at all, and still only a warning;
- `terraform apply -var environment=prod -var replicas=1`: a warning from `prod_redundancy`;
- set `"status"` in `health/shop.json` to `"down"` and run `terraform plan`: checks run on every plan too. Put it back afterwards.
