// Runs Terraform exercises with Terraform's own test framework. Each exercise gets a
// workspace in the build folder (kept between runs, so providers are installed once):
// the learner's top-level .tf files, the exercise's support files (files/) and its
// main.tftest.hcl are copied in, then `terraform init`, `terraform validate` and
// `terraform test -json` run there. Every `run` block is one test. When a run block
// errors, Terraform skips the ones after it; those are started again in a fresh
// `terraform test` that holds only the remaining run blocks, the way the Go and Python
// runners carry on after a crash, so one broken test never hides the rest.

import { spawn, type ChildProcess } from 'child_process';
import * as fs from 'fs';
import * as os from 'os';
import * as path from 'path';
import { exec } from './exec';
import { copyTree, resolveOnPath } from './fsutil';
import { kill, MAX_OUTPUT_BYTES, type BuildRequest, type BuildResult, type TestRunOptions, type TestRunSummary } from './runner';
import type { TestOutcome, ToolchainInfo } from './types';

/** `state_key` in run blocks (used to test `moved` blocks) arrived in Terraform 1.11. */
export const MIN_TERRAFORM: [number, number] = [1, 11];
const NONE: ToolchainInfo = { cmd: null, version: null, std: null, checks: false };
/** The first init of an exercise may download providers from the registry. */
const INIT_TIMEOUT_MS = 180_000;
const VALIDATE_TIMEOUT_MS = 60_000;
const TEST_TIMEOUT_MS = 120_000;
/** Support files of an exercise (modules, data files, templates) live in this folder next to its prompt. */
export const SUPPORT_DIR = 'files';
const TEST_DIR = 'tests';
const SOLUTION_FILE = 'main.tf';

export const TERRAFORM_MISSING_HELP =
  'No Terraform found. Install Terraform 1.11 or newer from https://developer.hashicorp.com/terraform/install (or: brew install hashicorp/tap/terraform), then run "Dojo: Refresh". Or set "dojo.terraform.path" to your terraform binary.';

/**
 * Environment for every terraform process: no update checks, no prompts, and none of the
 * learner's own TF_VAR_* or TF_CLI_ARGS* settings, which would change what the tests see.
 */
export function terraformEnv(extra: NodeJS.ProcessEnv = {}): NodeJS.ProcessEnv {
  const env: NodeJS.ProcessEnv = {};
  for (const [k, v] of Object.entries(process.env)) {
    if (/^TF_(VAR_|CLI_ARGS|WORKSPACE$|DATA_DIR$|INPUT$)/.test(k)) continue;
    env[k] = v;
  }
  return { ...env, CHECKPOINT_DISABLE: '1', TF_IN_AUTOMATION: '1', TF_INPUT: '0', ...extra };
}

/** Shares downloaded providers between all exercises (and the learner's own runs) through the build folder. */
function pluginCacheEnv(buildDir: string): NodeJS.ProcessEnv {
  const dir = process.env.TF_PLUGIN_CACHE_DIR || path.join(buildDir, 'terraform-plugins');
  fs.mkdirSync(dir, { recursive: true });
  return { TF_PLUGIN_CACHE_DIR: dir, TF_PLUGIN_CACHE_MAY_BREAK_DEPENDENCY_LOCK_FILE: 'true' };
}

// ---- finding Terraform ------------------------------------------------------------

function candidateCommands(preferred: string): string[] {
  const home = os.homedir();
  const exe = process.platform === 'win32' ? '.exe' : '';
  const list = [
    preferred,
    process.env.TERRAFORM,
    'terraform',
    '/opt/homebrew/bin/terraform',
    '/usr/local/bin/terraform',
    '/usr/bin/terraform',
    path.join(home, '.local', 'bin', `terraform${exe}`),
    path.join(home, 'bin', `terraform${exe}`),
    'tofu',
    '/opt/homebrew/bin/tofu',
    '/usr/local/bin/tofu',
  ];
  return [...new Set(list.filter((c): c is string => Boolean(c && c.trim())))];
}

interface Probe {
  cmd: string;
  version: [number, number, number];
  /** OpenTofu reports itself with the same JSON as Terraform. */
  tofu: boolean;
}

async function probe(cmd: string): Promise<Probe | null> {
  const r = await exec(cmd, ['version', '-json'], 20_000, terraformEnv());
  if (r.code !== 0) return null;
  try {
    const j = JSON.parse(r.stdout) as { terraform_version?: string };
    const m = /^(\d+)\.(\d+)\.(\d+)/.exec(j.terraform_version ?? '');
    if (!m) return null;
    const resolved = resolveOnPath(cmd);
    return { cmd: resolved, version: [Number(m[1]), Number(m[2]), Number(m[3])], tofu: /tofu/i.test(path.basename(resolved)) };
  } catch {
    return null;
  }
}

const newEnough = (v: [number, number, number]) => v[0] > MIN_TERRAFORM[0] || (v[0] === MIN_TERRAFORM[0] && v[1] >= MIN_TERRAFORM[1]);

/** Finds Terraform 1.11 or newer (or OpenTofu): the user's setting first, then TERRAFORM, then PATH and the usual install folders. */
export async function detectTerraform(preferred = ''): Promise<ToolchainInfo> {
  let tooOld: string | undefined;
  const seen = new Set<string>();
  for (const cmd of candidateCommands(preferred)) {
    const p = await probe(cmd);
    if (!p || seen.has(p.cmd)) continue;
    seen.add(p.cmd);
    const name = p.tofu ? 'OpenTofu' : 'Terraform';
    if (!newEnough(p.version)) {
      tooOld = tooOld ?? `${name} ${p.version.join('.')} (${p.cmd})`;
      continue;
    }
    return { cmd: p.cmd, version: `${name} v${p.version.join('.')}`, std: `${p.tofu ? 'tofu' : 'terraform'} ${p.version[0]}.${p.version[1]}`, checks: false };
  }
  return tooOld ? { ...NONE, tooOld } : NONE;
}

export function describeTerraform(tc: ToolchainInfo): string {
  if (!tc.cmd) return tc.tooOld ? `${tc.tooOld} is too old (need ${MIN_TERRAFORM.join('.')}+)` : 'no Terraform found';
  return tc.std ?? 'terraform';
}

export function terraformMissingHelp(tc: ToolchainInfo): string {
  if (tc.tooOld) return `Found ${tc.tooOld}, but Learning Dojo needs Terraform ${MIN_TERRAFORM.join('.')} or newer. Install a newer Terraform, or set "dojo.terraform.path".`;
  return TERRAFORM_MISSING_HELP;
}

// ---- diagnostics ------------------------------------------------------------------

export interface TfDiagnostic {
  severity: 'error' | 'warning';
  summary: string;
  detail?: string;
  range?: { filename: string; start: { line: number; column: number } };
  snippet?: { values?: Array<{ traversal: string; statement: string }> };
}

const isTestFile = (file: string) => file.endsWith('.tftest.hcl');
const oneLine = (s: string) => s.replace(/\s*\n\s*/g, ' ').trim();

/**
 * `main.tf:7:21: error: Summary: detail`, all on one line: the format the editor's
 * squiggles are parsed from (the same as gcc and clang). Null when the diagnostic has no location.
 */
export function compilerLine(d: TfDiagnostic): string | null {
  if (!d.range?.filename) return null;
  const text = oneLine([d.summary, d.detail].filter(Boolean).join(': '));
  return `${d.range.filename}:${d.range.start.line}:${d.range.start.column}: ${d.severity === 'warning' ? 'warning' : 'error'}: ${text}`;
}

/** A diagnostic as the learner reads it under a failed test: the assertion's message, or what went wrong and where. */
export function describeDiagnostic(d: TfDiagnostic, indent = '    '): string {
  const lines: string[] = [];
  // An assertion's error_message already says what was expected and what came out.
  if (d.summary === 'Test assertion failed' && d.detail) lines.push(...d.detail.split('\n'));
  else {
    lines.push(...[d.summary, d.detail].filter(Boolean).join(': ').split('\n'));
    for (const v of d.snippet?.values ?? []) lines.push(`  where ${v.traversal} ${v.statement}`);
  }
  if (d.range?.filename && !isTestFile(d.range.filename)) lines.push(`  (${d.range.filename}, line ${d.range.start.line})`);
  return lines.map((l) => (l ? indent + l : l)).join('\n');
}

/** Diagnostics from the JSON lines that `terraform init -json` and `terraform test -json` print. */
function diagnosticsIn(stdout: string): TfDiagnostic[] {
  const out: TfDiagnostic[] = [];
  for (const line of stdout.split(/\r?\n/)) {
    if (!line.startsWith('{')) continue;
    try {
      const j = JSON.parse(line) as { type?: string; diagnostic?: TfDiagnostic };
      if (j.type === 'diagnostic' && j.diagnostic) out.push(j.diagnostic);
    } catch {
      /* not JSON */
    }
  }
  return out;
}

/** Prints diagnostics: located ones in the compiler format (so they can be underlined), the rest as "Error: ...". */
function formatDiagnostics(diags: TfDiagnostic[]): string {
  return diags
    .map((d) => {
      const located = compilerLine(d);
      if (located) {
        const values = (d.snippet?.values ?? []).map((v) => `    where ${v.traversal} ${v.statement}`);
        return [located, ...values].join('\n');
      }
      return `${d.severity === 'warning' ? 'Warning' : 'Error'}: ${[d.summary, d.detail].filter(Boolean).join(': ')}`;
    })
    .join('\n');
}

// ---- the test file ----------------------------------------------------------------

/** Names of the run blocks in a .tftest.hcl file, in the order they run. */
export function terraformTestNames(source: string): string[] {
  return [...source.matchAll(/^run\s+"([^"]+)"/gm)].map((m) => m[1]);
}

/** "keeps_ids_stable" -> "keeps ids stable" */
export function terraformPrettyName(name: string): string {
  return name.replace(/[_-]+/g, ' ').trim();
}

export interface TestFileBlock {
  /** The run block's name, or null for other top-level blocks (variables, provider, mock_provider, ...). */
  run: string | null;
  text: string;
}

/**
 * Splits a test file into its top-level blocks. It relies on `terraform fmt` layout: a
 * block starts at column 0 and a multi-line block ends with a `}` alone at column 0.
 */
export function testFileBlocks(source: string): TestFileBlock[] {
  const lines = source.split(/\r?\n/);
  const blocks: TestFileBlock[] = [];
  let leading: string[] = [];
  for (let i = 0; i < lines.length; i++) {
    const head = lines[i];
    if (!/^[A-Za-z_]/.test(head)) {
      leading.push(head);
      continue;
    }
    let end = i;
    if (/\{\s*(#.*|\/\/.*)?$/.test(head)) {
      end = i + 1;
      while (end < lines.length && !/^\}\s*$/.test(lines[end])) end++;
    }
    const m = /^run\s+"([^"]+)"/.exec(head);
    blocks.push({ run: m ? m[1] : null, text: [...leading, ...lines.slice(i, end + 1)].join('\n') });
    leading = [];
    i = end;
  }
  return blocks;
}

/** Names of the earlier run blocks a block uses (`run.<name>.<output>`). */
function runReferences(text: string): string[] {
  return [...new Set([...text.matchAll(/\brun\.([A-Za-z_][\w-]*)/g)].map((m) => m[1]))];
}

// ---- workspaces -------------------------------------------------------------------

/**
 * Copies the exercise's support files (modules, data files, templates) into `dest`.
 * Variable files are left out of test workspaces: tests set every value they need.
 */
export function copySupportFiles(exerciseDir: string, dest: string, opts: { overwrite: boolean; withVarFiles: boolean }): string[] {
  return copyTree(path.join(exerciseDir, SUPPORT_DIR), dest, {
    overwrite: opts.overwrite,
    skip: (rel) => !opts.withVarFiles && /\.tfvars(\.json)?$/.test(rel),
  });
}

/** The learner's top-level .tf files (main.tf, and any variables.tf or outputs.tf they split out). */
function configFiles(dir: string): string[] {
  try {
    return fs
      .readdirSync(dir, { withFileTypes: true })
      .filter((e) => e.isFile() && e.name.endsWith('.tf'))
      .map((e) => e.name);
  } catch {
    return [];
  }
}

/**
 * Empties the exercise's test workspace (keeping installed providers and the lock file) and
 * fills it again. The test file goes in before `terraform init`, which installs the modules
 * that run blocks name in `module { source = ... }`.
 */
function prepareWorkspace(opts: TestRunOptions, testSource: string): string {
  const exerciseDir = path.dirname(opts.testFile);
  const ws = path.join(opts.buildDir, 'terraform', path.basename(exerciseDir));
  fs.mkdirSync(ws, { recursive: true });
  for (const name of fs.readdirSync(ws)) {
    if (name !== '.terraform' && name !== '.terraform.lock.hcl') fs.rmSync(path.join(ws, name), { recursive: true, force: true });
  }
  copySupportFiles(exerciseDir, ws, { overwrite: true, withVarFiles: false });
  for (const f of configFiles(opts.solutionDir)) fs.copyFileSync(path.join(opts.solutionDir, f), path.join(ws, f));
  fs.mkdirSync(path.join(ws, TEST_DIR), { recursive: true });
  fs.writeFileSync(path.join(ws, TEST_DIR, path.basename(opts.testFile)), testSource);
  return ws;
}

interface Step {
  ok: boolean;
  cancelled: boolean;
  diagnostics: TfDiagnostic[];
}

/** `terraform init`, then `terraform validate`: the "compile" step. Prints what the learner needs to see. */
async function initAndValidate(
  cmd: string,
  dir: string,
  env: NodeJS.ProcessEnv,
  backend: boolean,
  emit: (text: string) => void,
  signal?: AbortSignal,
): Promise<Step> {
  const initArgs = ['init', '-input=false', '-no-color', '-json', ...(backend ? [] : ['-backend=false'])];
  emit(`$ terraform init${backend ? '' : ' -backend=false'}\n`);
  let init = await execCancellable(cmd, initArgs, INIT_TIMEOUT_MS, env, dir, signal);
  if (init.code !== 0 && !signal?.aborted) {
    // Usually the lock file no longer matches the configuration's version constraints.
    init = await execCancellable(cmd, [...initArgs, '-upgrade'], INIT_TIMEOUT_MS, env, dir, signal);
  }
  if (signal?.aborted) return { ok: false, cancelled: true, diagnostics: [] };
  for (const line of init.stdout.split(/\r?\n/)) {
    // Show provider downloads: they explain why the first run of an exercise is slower.
    try {
      const j = JSON.parse(line) as { type?: string; '@message'?: string };
      if (j.type === 'log' && /^(Installing|Installed|Using|Reusing|Downloading)\b/.test(j['@message'] ?? '')) emit(`  ${j['@message']}\n`);
    } catch {
      /* not JSON */
    }
  }
  if (init.code !== 0) {
    let diags = diagnosticsIn(init.stdout);
    // "Terraform encountered problems during initialisation..." adds nothing to located errors.
    if (diags.some((d) => d.range)) diags = diags.filter((d) => d.range);
    emit(`${diags.length ? formatDiagnostics(diags) : `${init.stdout}${init.stderr}`.trim()}\n`);
    return { ok: false, cancelled: false, diagnostics: diags };
  }

  emit('$ terraform validate\n');
  const v = await execCancellable(cmd, ['validate', '-json', '-no-color', '-no-tests'], VALIDATE_TIMEOUT_MS, env, dir, signal);
  if (signal?.aborted) return { ok: false, cancelled: true, diagnostics: [] };
  let diags: TfDiagnostic[] = [];
  let valid = false;
  try {
    const j = JSON.parse(v.stdout) as { valid?: boolean; diagnostics?: TfDiagnostic[] };
    valid = j.valid === true;
    diags = j.diagnostics ?? [];
  } catch {
    emit(`${v.stdout}${v.stderr}`.trim() + '\n');
    return { ok: false, cancelled: false, diagnostics: [] };
  }
  if (diags.length) emit(`${formatDiagnostics(diags)}\n`);
  if (valid) emit('The configuration is valid.\n');
  return { ok: valid, cancelled: false, diagnostics: diags };
}

function execCancellable(cmd: string, args: string[], timeoutMs: number, env: NodeJS.ProcessEnv, cwd: string, signal?: AbortSignal) {
  return new Promise<{ code: number | null; stdout: string; stderr: string }>((resolve) => {
    const proc = spawn(cmd, args, { cwd, env, windowsHide: true });
    let stdout = '';
    let stderr = '';
    const onAbort = () => kill(proc);
    signal?.addEventListener('abort', onAbort, { once: true });
    if (signal?.aborted) onAbort();
    const timer = setTimeout(() => kill(proc), timeoutMs);
    proc.stdin.end();
    proc.stdout.on('data', (d: Buffer) => (stdout += d.toString()));
    proc.stderr.on('data', (d: Buffer) => (stderr += d.toString()));
    let finished = false;
    const done = (code: number | null, extra = '') => {
      if (finished) return;
      finished = true;
      clearTimeout(timer);
      signal?.removeEventListener('abort', onAbort);
      resolve({ code, stdout, stderr: stderr + extra });
    };
    proc.on('error', (e) => done(-1, `Could not start ${path.basename(cmd)}: ${e.message}\n`));
    proc.on('close', (code) => done(code));
  });
}

// ---- Run: init and validate in the learner's folder, then apply in a terminal -----

/**
 * Prepares the learner's exercise folder as a real working directory (support files,
 * `terraform init`, `terraform validate`); the terminal then runs `terraform apply`
 * there, so state is kept between runs and later runs show updates and replacements.
 */
export async function buildTerraform(req: BuildRequest): Promise<BuildResult> {
  const { tc } = req;
  if (!tc.cmd) throw new Error('No Terraform');
  const dir = req.solutionDir;
  if (req.testFile) copySupportFiles(path.dirname(req.testFile), dir, { overwrite: false, withVarFiles: true });
  let output = '';
  const emit = (t: string) => {
    output += t;
    req.onOutput?.(t);
  };
  const env = terraformEnv(pluginCacheEnv(path.dirname(req.outFile)));
  const step = await initAndValidate(tc.cmd, dir, env, true, emit, req.signal);
  return { ok: step.ok, cancelled: step.cancelled, output, command: { path: tc.cmd, args: [`-chdir=${dir}`, 'apply', '-auto-approve'] } };
}

// ---- the tests ----------------------------------------------------------------------

interface TestEvent {
  type?: string;
  '@testrun'?: string;
  test_run?: { run: string; progress: string; status?: string };
  diagnostic?: TfDiagnostic;
}

interface TestProcess {
  /** Diagnostics not tied to one run block (a problem with the whole test file, or cleanup). */
  general: TfDiagnostic[];
  current: string | null;
  code: number | null;
  stalled: boolean;
}

export async function runTerraformTests(opts: TestRunOptions): Promise<TestRunSummary> {
  const { tc } = opts;
  let output = '';
  let bytes = 0;
  const emit = (t: string) => {
    bytes += t.length;
    if (bytes > MAX_OUTPUT_BYTES) return;
    output += t;
    opts.onOutput?.(t);
  };
  const paint = (code: string, text: string) => (opts.color ? `\x1b[${code}m${text}\x1b[0m` : text);
  const summary = (extra: Partial<TestRunSummary>): TestRunSummary => ({
    compiled: false,
    cancelled: false,
    timedOut: false,
    exitCode: null,
    signal: null,
    durationMs: 0,
    results: null,
    passedAll: false,
    output,
    ...extra,
  });
  if (!tc.cmd) throw new Error('No Terraform');
  const started = Date.now();

  try {
    const source = fs.readFileSync(opts.testFile, 'utf8');
    const names = terraformTestNames(source);
    const blocks = testFileBlocks(source);
    const ws = prepareWorkspace(opts, source);
    const env = terraformEnv(pluginCacheEnv(opts.buildDir));

    const step = await initAndValidate(tc.cmd, ws, env, false, emit, opts.signal);
    if (step.cancelled) return summary({ cancelled: true });
    if (!step.ok) return summary({ exitCode: 1, durationMs: Date.now() - started });
    if (names.length === 0) {
      emit(`${paint('31', 'No tests found.')}\n`);
      return summary({ compiled: true, exitCode: 1 });
    }

    const results = new Map<string, { ok: boolean; message: string }>();
    const record = (name: string, ok: boolean, message: string) => {
      if (results.has(name)) return;
      results.set(name, { ok, message });
      const shown = terraformPrettyName(name);
      emit(ok ? `${paint('32', '[ PASS ]')} ${shown}\n` : `${paint('31', '[ FAIL ]')} ${shown}\n${message}\n`);
    };
    const testPath = path.join(ws, TEST_DIR, path.basename(opts.testFile));
    const located = new Set<string>();
    let remaining = names.slice();
    let timedOut = false;
    let firstRun = true;

    while (remaining.length && !opts.signal?.aborted) {
      const keep = new Set(remaining);
      const text = firstRun ? source : `${blocks.filter((b) => b.run === null || keep.has(b.run)).map((b) => b.text).join('\n\n')}\n`;
      fs.writeFileSync(testPath, text);
      const skipped = remaining.length === 1 ? 'the run block that was skipped' : `the ${remaining.length} run blocks that were skipped`;
      emit(firstRun ? '$ terraform test\n' : `$ terraform test  (again, with ${skipped})\n`);
      firstRun = false;

      const run = await testProcess(
        tc.cmd,
        ws,
        env,
        opts.signal,
        (name) => emit(`${paint('2', '[ RUN  ]')} ${terraformPrettyName(name)}\n`),
        (name, status, diags) => {
          if (status === 'skip' || !keep.has(name)) return;
          const errors = diags.filter((d) => d.severity === 'error');
          // Errors in the learner's files are also printed in the compiler format, so they get underlined.
          for (const d of errors) {
            const line = d.range && !isTestFile(d.range.filename) ? compilerLine(d) : null;
            if (line && !located.has(line)) {
              located.add(line);
              emit(`${line}\n`);
            }
          }
          if (status === 'pass') record(name, true, '');
          else record(name, false, unique((errors.length ? errors : diags).map((d) => describeDiagnostic(d))).join('\n') || `    run block finished with status "${status}"`);
        },
      );
      if (opts.signal?.aborted) break;
      if (run.stalled) {
        timedOut = true;
        const msg = `    timed out after ${TEST_TIMEOUT_MS / 1000}s`;
        if (run.current) record(run.current, false, msg);
      }
      const before = remaining.length;
      remaining = remaining.filter((n) => !results.has(n));
      if (run.stalled || remaining.length === before) {
        const why = run.general.filter((d) => d.severity === 'error').map((d) => describeDiagnostic(d)).join('\n');
        for (const n of remaining) record(n, false, why || (run.stalled ? '    did not run: an earlier run block timed out' : `    did not run (terraform test exited with code ${run.code})`));
        remaining = [];
      }
      // A skipped run block that uses the outputs of a failed one cannot pass on its own.
      for (const n of remaining) {
        const block = blocks.find((b) => b.run === n);
        const failedDep = runReferences(block?.text ?? '').find((dep) => results.get(dep)?.ok === false);
        if (failedDep) record(n, false, `    uses the result of the run block "${terraformPrettyName(failedDep)}", which did not pass`);
      }
      remaining = remaining.filter((n) => !results.has(n));
    }

    const cancelled = Boolean(opts.signal?.aborted);
    const tests: TestOutcome[] = names
      .filter((n) => results.has(n))
      .map((n) => ({ name: terraformPrettyName(n), ok: results.get(n)!.ok, message: results.get(n)!.message }));
    const passed = tests.filter((t) => t.ok).length;
    const failed = names.length - passed;
    emit(`\n${paint(failed ? '31' : '32', `${passed} of ${names.length} tests passed`)}\n`);
    return summary({
      compiled: true,
      cancelled,
      timedOut,
      exitCode: failed ? 1 : 0,
      durationMs: Date.now() - started,
      results: { passed, failed, total: names.length, tests },
      passedAll: !cancelled && !timedOut && failed === 0 && tests.length === names.length,
    });
  } catch (e) {
    emit(`Could not run the tests: ${(e as Error).message}\n`);
    return summary({ durationMs: Date.now() - started });
  }
}

const unique = (items: string[]) => [...new Set(items)];

/**
 * One `terraform test -json`, read event by event. A run block's diagnostics arrive after
 * its "complete" event, so its result is passed on when the next other event (or the end) comes.
 */
function testProcess(
  cmd: string,
  dir: string,
  env: NodeJS.ProcessEnv,
  signal: AbortSignal | undefined,
  onStart: (name: string) => void,
  onFinish: (name: string, status: string, diagnostics: TfDiagnostic[]) => void,
): Promise<TestProcess> {
  return new Promise((resolve) => {
    const result: TestProcess = { general: [], current: null, code: null, stalled: false };
    let finishing: { name: string; status: string; diagnostics: TfDiagnostic[] } | null = null;
    const flush = () => {
      if (finishing) onFinish(finishing.name, finishing.status, finishing.diagnostics);
      finishing = null;
    };
    let proc: ChildProcess;
    try {
      proc = spawn(cmd, ['test', '-json', '-no-color'], { cwd: dir, env, windowsHide: true });
    } catch (e) {
      result.general.push({ severity: 'error', summary: `Could not start ${path.basename(cmd)}`, detail: (e as Error).message });
      resolve(result);
      return;
    }
    const onAbort = () => kill(proc);
    signal?.addEventListener('abort', onAbort, { once: true });
    if (signal?.aborted) onAbort();
    const timer = setTimeout(() => {
      result.stalled = true;
      kill(proc);
    }, TEST_TIMEOUT_MS);
    proc.stdin?.end();
    let pending = '';
    const handle = (line: string) => {
      if (!line.startsWith('{')) return;
      let ev: TestEvent;
      try {
        ev = JSON.parse(line) as TestEvent;
      } catch {
        return;
      }
      if (ev.type === 'diagnostic' && ev.diagnostic) {
        const run = ev['@testrun'];
        if (run && finishing?.name === run) finishing.diagnostics.push(ev.diagnostic);
        else if (!run) result.general.push(ev.diagnostic);
        return;
      }
      if (ev.type === 'test_run' && ev.test_run && ev.test_run.progress !== 'complete' && ev.test_run.run === finishing?.name) return;
      flush();
      if (ev.type === 'test_run' && ev.test_run) {
        if (ev.test_run.progress === 'starting') {
          result.current = ev.test_run.run;
          onStart(ev.test_run.run);
        }
        if (ev.test_run.progress === 'complete' && ev.test_run.status) {
          finishing = { name: ev.test_run.run, status: ev.test_run.status, diagnostics: [] };
          if (result.current === ev.test_run.run) result.current = null;
        }
      }
    };
    proc.stdout?.on('data', (d: Buffer) => {
      pending += d.toString();
      const cut = pending.lastIndexOf('\n');
      if (cut < 0) return;
      for (const line of pending.slice(0, cut).split(/\r?\n/)) handle(line);
      pending = pending.slice(cut + 1);
    });
    let stderr = '';
    proc.stderr?.on('data', (d: Buffer) => (stderr += d.toString()));
    let finished = false;
    const finish = (code: number | null) => {
      if (finished) return;
      finished = true;
      clearTimeout(timer);
      signal?.removeEventListener('abort', onAbort);
      for (const line of pending.split(/\r?\n/)) handle(line);
      flush();
      if (stderr.trim()) result.general.push({ severity: 'error', summary: 'terraform test', detail: stderr.trim() });
      result.code = code;
      resolve(result);
    };
    proc.on('error', (e) => {
      stderr += `Could not start ${path.basename(cmd)}: ${e.message}`;
      finish(-1);
    });
    proc.on('close', (code) => finish(code));
  });
}
