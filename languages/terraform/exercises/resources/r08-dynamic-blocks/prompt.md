# Dynamic blocks

## Concept

Inside a resource, two things look alike but are not:

- an **argument** assigns a value: `name = "web"`, `tags = { team = "platform" }`. Any expression works on the right, for expressions included.
- a **nested block** is part of the resource's structure, defined by its schema: `ingress { ... }` in a security group, `source { ... }` in an archive. Blocks are written out, not computed: no expression can produce them.

When the number of nested blocks is fixed, write them out. When it comes from a variable, a **`dynamic` block** generates them:

```hcl
variable "ingress_rules" {
  type = map(object({
    port        = number
    cidr_blocks = list(string)
  }))
  default = {
    https = { port = 443, cidr_blocks = ["0.0.0.0/0"] }
    ssh   = { port = 22, cidr_blocks = ["10.0.0.0/8"] }
  }
}

resource "aws_security_group" "web" {
  name   = "web"
  vpc_id = var.vpc_id

  dynamic "ingress" {
    for_each = var.ingress_rules
    iterator = rule

    content {
      description = rule.key
      from_port   = rule.value.port
      to_port     = rule.value.port
      protocol    = "tcp"
      cidr_blocks = rule.value.cidr_blocks
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
```

- The label (`"ingress"`) is the **type of block to generate**.
- `for_each` takes any collection: one block per element, none for an empty one.
- `content { ... }` is the body of each generated block.
- In `content`, the current element is named after the block (`ingress.key`, `ingress.value`), or after **`iterator`** if you set one (`rule.key`, `rule.value`). For a list, `key` is the index.

Static and dynamic blocks mix freely, even of the same type: a fixed `ingress` block for health checks can sit next to the generated ones. A common trick makes a block optional: `for_each = var.logging_bucket == null ? [] : [var.logging_bucket]` gives zero blocks or one.

### When not to use them

Dynamic blocks hide the shape of a resource: a reader has to run the loop in their head, and the plan is harder to follow. So:

- If the blocks are known and few, write them out. Three static `ingress` blocks beat a variable that only ever holds the same three rules.
- In modules, do not wrap every block in `dynamic` "in case someone needs it". Add flexibility when a caller needs it.
- If the provider offers a separate resource for the repeated thing, prefer it. AWS has `aws_vpc_security_group_ingress_rule`: with `for_each`, every rule gets its own address in state and changes on its own, instead of a change to one rule rewriting the whole group.

### Packaging files

`hashicorp/archive` builds zip files. Its `archive_file` data source can take one nested `source` block per file, each with a `filename` (the path inside the zip) and its `content`. It writes the zip while Terraform plans, and reports `output_path` and checksums such as `output_base64sha256`. That is how AWS Lambda code is often deployed: the zip goes to `aws_lambda_function`, and the hash tells Lambda whether the code changed.

```hcl
resource "aws_lambda_function" "thumbnailer" {
  function_name    = "thumbnailer"
  filename         = data.archive_file.package.output_path
  source_code_hash = data.archive_file.package.output_base64sha256
  handler          = "handler.handler"
  runtime          = "python3.13"
  role             = aws_iam_role.lambda.arn
}
```

## Your task

`main.tf` already requires `hashicorp/archive` and declares three variables:

- `function_name`: string, default `"thumbnailer"`
- `app_version`: string, default `"1.0.0"`
- `source_files`: map(string) from file name to file content, default `{ "handler.py" = "def handler(...)...", "settings.json" = "{...}" }`

Add:

1. A data source `archive_file` named `package` that writes a zip (`type = "zip"`) to `"${path.module}/build/<function_name>.zip"`, holding:
   - a file `VERSION` whose content is `app_version`, from one **static** `source` block;
   - one more file per entry of `source_files` (named after the key, with the value as content), from a **dynamic** `source` block.

   With the defaults, the zip holds `VERSION`, `handler.py` and `settings.json`. With `source_files = {}` it holds only `VERSION`.
2. An output `package_path`: the zip's `output_path`.
3. An output `source_code_hash`: the zip's `output_base64sha256`.

## Try it

Press **Run**, then open `build/thumbnailer.zip` in the exercise folder (or run `unzip -l build/thumbnailer.zip`). Add an entry to the default of `source_files`, Run again and list the zip once more.

Run it twice without changes: the hash stays the same, because the archive provider writes the same bytes for the same files. That is what lets Lambda skip a deployment when nothing changed.
