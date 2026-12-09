# Adding exercises

Each language has its own catalogue under `languages/<id>/` (`cpp`, `go`, `python`, `terraform`):

```
languages/<id>/
  exercises/tracks.json            track order, titles and blurbs
  exercises/<track>/<id>/          one folder per exercise
  reference/<id>/solution.<ext>    the reference solution
  include/                         shared test helpers (dojo.h, dojo_test.go, dojo_test.py + dojo_runner.py; none for Terraform)
```

Exercises appear in folder-name order, so prefix ids with a number (`g12-...`). Ids repeat across languages on purpose (both have `g01-adjacency-list`); progress and the learner's files are kept apart per language.

Each exercise folder holds:

| File | Purpose |
| --- | --- |
| `exercise.json` | `title`, `summary`, `concepts[]`, `minutes`, `hints[]` (at least 3, from nudge to near-answer). |
| `prompt.md` | The statement. Starts with `# Title`; the panel hides that first line. Fence code with ` ```cpp `, ` ```go `, ` ```python ` or ` ```hcl ` for highlighting. |
| `starter.cpp` / `starter.go` / `starter.py` / `starter.tf` | What the learner begins with: signatures and `TODO`s. It must **fail** the tests, and have a scratch `main` (not for Terraform). |
| `test.cpp` / `solution_test.go` / `test_solution.py` / `main.tftest.hcl` | The tests (see below). |
| `files/` (optional) | Support files copied next to the learner's solution (never over their own copies). Only Terraform uses them so far. |

The reference solution must **pass** every test and its `main` must exit 0.

## C++

`test.cpp` includes `dojo.h`, then `solution.cpp`, then declares `TEST(...)` cases:

```cpp
#include "dojo.h"
#include "solution.cpp"

TEST(adds_small_numbers) {
  CHECK_EQ(add(2, 3), 5);
}
```

## Go

`solution_test.go` is `package main`, uses the helpers from `include/dojo_test.go` (`Equal`, `True`, `False`, `Near`) and has plain `TestXxx` functions. The runner compiles your `solution.go`, the exercise's `solution_test.go` and `dojo_test.go` together in a throw-away module:

```go
package main

import "testing"

func TestAddsSmallNumbers(t *testing.T) {
	Equal(t, Add(2, 3), 5)
}
```

Only use language features up to Go 1.22: `npm run verify` pins the module's language version to it.

## Python

`test_solution.py` imports the names it needs from `solution` (explicitly, so a renamed function gives a clear message) and the helpers from `dojo_test` (`equal`, `true`, `false`, `near`, `raises`, and `frame_equal` / `series_equal` for pandas), and has top-level `test_*` functions, which run in source order:

```python
from dojo_test import equal, raises
from solution import add


def test_adds_small_numbers():
    equal(add(2, 3), 5)
```

`equal` checks types as well as values (`2` is not `2.0`), but treats NumPy numbers as the Python numbers they hold. Starter functions `raise NotImplementedError`, which the runner reports as "not written yet". The scratch `main` is an `if __name__ == "__main__":` block; the reference's must run cleanly, so write any files it needs into a `tempfile.TemporaryDirectory()`, never next to the solution. Tests that need files do the same.

`include/dojo_runner.py` runs the tests. It prints one event per test on stdout (prefixed with `\x1edojo `), sends everything the learner prints to stderr, and reports syntax and import errors as `path:line:col: error: message` so the extension can underline them.

Stick to Python 3.10 features, and to pandas APIs that behave the same in pandas 2 and 3 (pandas 3 infers a `str` dtype where pandas 2 used `object`; build expected frames with the same constructors, or compare `.tolist()`). Verify with both if you can: `PYTHON=/path/to/python npm run verify -- --lang python`.

## Terraform

The learner writes `main.tf` (and may split it into more top-level `.tf` files). The tests are Terraform's own: `main.tftest.hcl`, where every `run` block is one test. The runner copies the learner's top-level `.tf` files, the exercise's `files/` folder and the test file into a workspace under `.dojo/build/terraform/<id>/`, then runs `terraform init -backend=false`, `terraform validate -no-tests` and `terraform test -json` there. Terraform 1.11 or newer is required (run blocks' `state_key`).

```hcl
run "greets_whoever_is_named" {
  variables {
    name = "Ada"
  }

  assert {
    condition     = output.greeting == "Hello, Ada!"
    error_message = "With name = \"Ada\", expected \"Hello, Ada!\", got ${jsonencode(output.greeting)}."
  }
}
```

Rules for the files:

- **Format everything with `terraform fmt`** (`terraform fmt -recursive languages/terraform`). The runner relies on it: a top-level block in the test file starts at column 0 and a multi-line one ends with `}` alone at column 0.
- **Run blocks** are named as sentences in snake_case (`keeps_ids_stable_when_an_item_is_removed`); they are shown with spaces. Keep each about one behaviour. Runs default to `command = apply`, which is what you want; use `command = plan` with `expect_failures` for validations that must reject input.
- **The `error_message` says what was expected and what came out**: `got ${jsonencode(output.x)}`. It is the only explanation the learner sees. Never interpolate a sensitive value into it.
- **Compare collections with `jsonencode(a) == jsonencode(b)`** (or convert both sides with `tolist`/`tomap`). `==` compares types too, so a `list(string)` output never equals the tuple literal `["a", "b"]`. Scalars can be compared directly.
- **Each run block sets the variables it relies on**, unless it is testing a default. Variables a test sets but the learner has not declared are ignored, so an unfinished starter fails the assertion instead.
- **State carries over** between run blocks in a file (for the main configuration), so a test can apply, change a variable, apply again and compare with `run.<earlier>.<output>`: that is how to test update in place versus replacement, or that `for_each` keys keep identities. A run block with a `module { source = "./before" }` block and the same `state_key` as later run blocks can create "old" state for testing `moved` and `removed` blocks.
- When a run block **errors** (rather than failing an assertion), Terraform skips the rest of the file. The runner then runs the skipped blocks again on their own, so the learner still gets a result for each one; a skipped block that uses `run.<name>` of a failed block is failed straight away. Prefer conditions that evaluate to false on the starter rather than ones that error, though: the message is clearer.
- **The starter** must pass `terraform validate` and fail the tests. Declare what the learner should not have to retype, and leave `# TODO` comments for the rest. A placeholder `value = null # TODO: ...` in an output makes its tests fail cleanly.
- **The reference** (`reference/<id>/main.tf`) passes every test and must also `terraform apply` cleanly on its own with no input: give every variable a default, or put values in `files/terraform.tfvars`. Variable files (`*.tfvars`) are copied to the learner's folder but kept out of the test workspace, so tests never depend on them.
- **Support files** (`files/`): local modules (`files/modules/<name>/main.tf`), data files, templates, a `terraform.tfvars` to show how values are supplied, or a `before/` configuration for refactoring tests. Reference them from `main.tf` as `"${path.module}/..."` or `./modules/<name>`.
- **No cloud.** Use the built-in `terraform_data` resource and `terraform_remote_state` data source, plus these small official providers when a lesson needs a real provider: `hashicorp/random` (`~> 3.6`), `hashicorp/local` (`~> 2.5`) and `hashicorp/archive` (`~> 2.7`). They are downloaded once per machine into the build folder's plugin cache; the first run of an exercise that needs one needs network access. Never use providers or data sources that call out to the network at plan or apply time (no `http`, no clouds). Show cloud resources (`aws_s3_bucket`, ...) in the prompt to connect the idea to real work.
- **Prompts** have `## Concept` (explain the idea with small `hcl` examples, often a real cloud example), `## Your task` (a numbered list naming every variable, output and resource the tests use, with types and examples) and usually `## Try it` (what to do with Run, which applies `main.tf` in the exercise folder and keeps state there, or with `terraform console`, `plan`, `output` and `state list` in a terminal).

## Checking your work

Run `npm run verify` (or `npm run verify -- --lang go f0`) after every change. It builds each exercise, checks that the starter fails and the reference passes, and reports any exercise that breaks either rule. For Terraform it also checks that the reference applies cleanly with no input (`npm run verify -- --lang terraform r0`).

Tips: name tests as sentences (`adds_small_numbers`, `TestAddsSmallNumbers`; both are shown with spaces); keep each test about one behaviour; make failure messages explain *what* was expected.
