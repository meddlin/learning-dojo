import * as fs from 'fs';
import * as path from 'path';

export interface CopyOptions {
  /** Replace files that already exist in the destination (default: keep them). */
  overwrite?: boolean;
  /** Leave out files whose path relative to `src` (with "/" separators) matches. */
  skip?: (rel: string) => boolean;
}

/** Copies every file under `src` into `dest`, creating folders as needed. A missing `src` copies nothing. */
export function copyTree(src: string, dest: string, opts: CopyOptions = {}): string[] {
  const copied: string[] = [];
  const walk = (rel: string) => {
    let entries: fs.Dirent[];
    try {
      entries = fs.readdirSync(path.join(src, rel), { withFileTypes: true });
    } catch {
      return;
    }
    for (const e of entries) {
      const childRel = rel ? `${rel}/${e.name}` : e.name;
      if (e.isDirectory()) {
        walk(childRel);
        continue;
      }
      if (!e.isFile() || opts.skip?.(childRel)) continue;
      const to = path.join(dest, ...childRel.split('/'));
      if (!opts.overwrite && fs.existsSync(to)) continue;
      fs.mkdirSync(path.dirname(to), { recursive: true });
      fs.copyFileSync(path.join(src, ...childRel.split('/')), to);
      copied.push(childRel);
    }
  };
  walk('');
  return copied;
}

/** The absolute path of `cmd` found on PATH (or `cmd` itself when it already names a file or is not found). */
export function resolveOnPath(cmd: string, env: NodeJS.ProcessEnv = process.env): string {
  if (!cmd || cmd.includes('/') || cmd.includes('\\')) return cmd;
  const exts = process.platform === 'win32' ? (env.PATHEXT ?? '.EXE;.CMD;.BAT').split(';').concat('') : [''];
  for (const dir of (env.PATH ?? '').split(path.delimiter)) {
    if (!dir) continue;
    for (const ext of exts) {
      const file = path.join(dir, cmd + ext.toLowerCase());
      try {
        if (fs.statSync(file).isFile()) {
          fs.accessSync(file, fs.constants.X_OK);
          return file;
        }
      } catch {
        /* not here */
      }
    }
  }
  return cmd;
}
