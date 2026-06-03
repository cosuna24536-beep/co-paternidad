import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { delimiter, join } from 'node:path';

const args = [
  '--yes',
  'firebase-tools@15.18.0',
  'emulators:exec',
  '--project',
  'demo-coparenting-mx',
  '--only',
  'firestore,storage',
  'node tests/firebase/run-rules-tests.mjs'
];

process.exitCode = runNpx(args);

function runNpx(args) {
  const localJdk = join(process.cwd(), '.tools', 'jdk-21');
  const javaBin = join(localJdk, 'bin');
  const env = { ...process.env };

  if (existsSync(join(javaBin, process.platform === 'win32' ? 'java.exe' : 'java'))) {
    const currentPath = env.Path ?? env.PATH ?? '';
    env.JAVA_HOME = localJdk;
    env.PATH = `${javaBin}${delimiter}${currentPath}`;
    env.Path = env.PATH;
  }

  const command = ['npx', ...args].map(quoteShellArg).join(' ');
  const result = spawnSync(command, {
    env,
    shell: true,
    stdio: 'inherit'
  });

  return result.status ?? 1;
}

function quoteShellArg(value) {
  if (!/[()\s";&|<>^]/.test(value)) {
    return value;
  }

  return `"${value.replace(/"/g, '\\"')}"`;
}
