# Learning Dojo

Learn **C/C++**, **Go**, **Python** and **Terraform** by writing the code yourself, inside VS Code. Learning Dojo gives you 143 hands-on exercises (32 in C++, 42 in Go, 30 in Python, 39 in Terraform), tests that run on your own toolchain, spaced review so the material sticks, and an optional tutor that runs on a local [Ollama](https://ollama.com) model, so nothing leaves your machine.

C++ and Go follow the same path: fundamentals (integers, pointers, memory, structs) through **graph traversal** (BFS, DFS, shortest paths, topological sort, union-find, Dijkstra and more) to **matrix transforms** (rotation, spirals, multiplication, homogeneous coordinates, transform pipelines). Go also has a short **syntax primer** first.

Python goes from the **basics** (numbers, strings, control flow, functions, exceptions, comprehensions and generators, classes) through the built-in **data structures** (lists, tuples, dicts, sets, `collections`, stacks and queues, sorting and heaps) and **files and CSV** (text files, the `csv` module, cleaning messy data, reports, JSON) to everyday **pandas** (DataFrames, `read_csv`, filtering, new columns, missing data, groupby, sorting and ranking, merging, pivot and melt, dates).

Terraform takes you from the **basics** (HCL, outputs, variables and types, locals, your first resources, plan and apply, conditionals, input validation) through **expressions and functions** (strings, collections, `for` expressions, splats, CIDR math, templates, optional attributes, data files), **resources and providers** (`count`, `for_each`, lifecycle rules, pre- and postconditions, data sources, version constraints, dynamic blocks), **modules** (calling, composing and writing them, `for_each` over modules, refactoring with `moved`) and **state and operations** (remote state, `import` blocks, sensitive values, environments and workspaces, `check` blocks) to five **projects** in the patterns real teams use. The last project ends with a roadmap of what to learn next; see also [docs/TERRAFORM-ROADMAP.md](docs/TERRAFORM-ROADMAP.md). Everything runs locally with Terraform's own `terraform test`: no cloud account needed.

## How it works

1. Open the **Dojo** view in the Activity Bar and choose a folder for your work. Use a dedicated folder or the one you already have open. Your code and progress are plain files there, so you can put them in git.
2. **Pick a language** with the `C++` / `Go` / `Python` / `Terraform` item in the status bar, or the button at the top of the Path view (or run *Dojo: Switch Language*). Each language has its own exercises, progress, review schedule and tutor chats, and remembers where you were.
3. Pick an exercise. The statement opens on the left and your `solution.cpp` / `solution.go` / `solution.py` / `main.tf` on the right.
4. Press **Cmd/Ctrl+Enter** to run the tests. Failures show up in the Test Explorer, compiler errors are underlined in your file and listed in Problems.
5. Stuck? Ask the tutor, or reveal hints one at a time. The reference solution unlocks only after you have tried the tests and used every hint, and looking at it schedules a quick review for the next day.
6. Solved exercises come back for review after 1, 3, 7, 21 and 60 days. You re-solve them from a blank file.

Your folder ends up like this:

```
my-dojo/
  .dojo/progress.json        progress for every language (build products are git-ignored)
  cpp/foundations/f01-ints-and-overflow/solution.cpp
  go/foundations/f01-ints-and-overflow/solution.go
  python/pandas/pd06-groupby/solution.py
  terraform/modules/m01-calling-a-module/main.tf   (plus the exercise's support files, such as modules/)
```

## Features

- **Real toolchains, real tests.** C++ is built with `clang++` or `g++` (C++20, falling back to C++17) with AddressSanitizer and UndefinedBehaviorSanitizer when available. Go is built with your `go` (1.22 or newer) and, where the machine supports it, the race detector. Out-of-bounds access, overflow and data races become readable errors. Python runs with your interpreter (3.10 or newer); syntax and import errors are underlined, and type mismatches such as `2` versus `2.0` are pointed out. Terraform exercises are tested with `terraform test` (each `run` block is one test) after `init` and `validate`, whose errors are underlined in `main.tf`.
- **Test Explorer integration.** Each exercise and each test case is listed under Testing, for the language you are on. In Go and Python, a test that panics, crashes or hangs is reported on its own and the rest still run; in Terraform, a run block that errors no longer hides the ones after it.
- **Run your own `main()`** (in Python, the `if __name__ == "__main__":` block) in a real terminal with **Cmd/Ctrl+Shift+Enter** to experiment with input and output. For Terraform, Run initialises your exercise folder and runs `terraform apply` there, keeping state between runs, so you see real plans: creates, updates in place and replacements. Use `terraform console`, `plan`, `output` and `state list` in the same folder.
- **Practice mode.** One command switches off autocomplete, parameter hints and AI inline suggestions in your dojo folder, so you recall syntax instead of accepting it.
- **Local tutor.** Three styles: *Guide me* (questions and nudges, no solutions), *Explain* (concepts with other examples) and *Show code* (code, then retype it from memory). It knows which language you are learning, and can see your code and the last test output; one checkbox turns that off.
- **Progress tracking** in `.dojo/progress.json`, with a status bar summary and a badge for reviews that are due.

## Requirements

You only need the toolchain for the language you want to use. A language whose toolchain is missing still lists its exercises, and tells you what to install when you try to run one.

- **C++:** `clang++` or `g++`. macOS: `xcode-select --install`. Linux: install `g++` or `clang`. Windows: MSYS2/MinGW-w64 or LLVM clang (MSVC is not supported).
- **Go:** Go 1.22 or newer from <https://go.dev/dl/> (or `brew install go`). Builds run in throw-away modules with `GOTOOLCHAIN=local`, so nothing is downloaded and your own modules are untouched. The extension does not need the Go extension, but installing it gives you gopls and gofmt on save.
- **Python:** Python 3.10 or newer. The *pandas* track also needs **pandas 2 or newer**; the other Python tracks use only the standard library. The easiest set-up is a virtual environment that Learning Dojo finds by itself:

  ```bash
  python3 -m venv ~/.dojo-venv
  ~/.dojo-venv/bin/python -m pip install pandas
  ```

  Otherwise it uses `dojo.python.path`, then `PYTHON`, an active virtual environment or conda environment, then `python3` on `PATH`, preferring an interpreter that has pandas.
- **Terraform:** Terraform 1.11 or newer (<https://developer.hashicorp.com/terraform/install>, or `brew install hashicorp/tap/terraform`). OpenTofu's `tofu` is used when no `terraform` is found, but the curriculum is only verified with Terraform. Most exercises use only Terraform's built-in features; a few use the small official `random`, `local` and `archive` providers, which are downloaded once (network needed the first time) into a shared cache in `.dojo/build/`. Nothing talks to a cloud.
- For the tutor only: [Ollama](https://ollama.com) running locally and at least one model, for example `ollama pull qwen2.5-coder:7b`.

The extension runs code you write, so it needs a **trusted workspace** and does not work in virtual workspaces.

## Settings

| Setting | Default | Purpose |
| --- | --- | --- |
| `dojo.compiler` | auto | C++ compiler command or path, for example `g++-14`. |
| `dojo.sanitizers` | `true` | Build C++ tests with ASan and UBSan when supported. |
| `dojo.go.path` | auto | Path to the `go` binary. Falls back to `GO`, `GOROOT`, `PATH` and the usual install folders. |
| `dojo.go.race` | `true` | Build Go with the race detector when the machine can (needs cgo). |
| `dojo.python.path` | auto | Python interpreter, for example a virtual environment's `bin/python`. |
| `dojo.terraform.path` | auto | Path to `terraform` (or `tofu`). Falls back to `TERRAFORM`, then `PATH` and the usual install folders. |
| `dojo.tutor.enabled` | `true` | Show the tutor chat. |
| `dojo.tutor.ollamaUrl` | auto | Ollama server. Falls back to `OLLAMA_URL`, `OLLAMA_HOST`, then `http://127.0.0.1:11434`. |
| `dojo.tutor.model` | first installed | Model for the tutor. |
| `dojo.tutor.mode` | `socratic` | Tutor style. |

## Privacy

Nothing is sent anywhere except to the Ollama server you configure (by default on your own machine). There is no telemetry.

## Development

```bash
npm install
npm run build        # bundles src/ to dist/extension.js
npm test             # core library and extension tests (uses a fake VS Code API)
npm run verify       # builds every exercise: starters must fail, reference solutions must pass
npm run verify -- --lang go g0   # one language, ids starting with g0
PYTHON=~/.dojo-venv/bin/python npm run verify -- --lang python   # Python needs pandas for the pandas track
npm run verify -- --lang terraform   # also checks that every reference applies with no input
```

Press **F5** (the *Run Extension* launch configuration) to start an Extension Development Host.
See [docs/PUBLISHING.md](docs/PUBLISHING.md) for releasing, and [docs/ADDING-EXERCISES.md](docs/ADDING-EXERCISES.md) for authoring new ones.
