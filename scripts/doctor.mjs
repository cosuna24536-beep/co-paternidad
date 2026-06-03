import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';

const root = process.cwd();
const mobileEnvPath = join(root, 'apps', 'mobile', '.env');
const requiredFirebaseKeys = [
  'EXPO_PUBLIC_FIREBASE_API_KEY',
  'EXPO_PUBLIC_FIREBASE_AUTH_DOMAIN',
  'EXPO_PUBLIC_FIREBASE_PROJECT_ID',
  'EXPO_PUBLIC_FIREBASE_STORAGE_BUCKET',
  'EXPO_PUBLIC_FIREBASE_MESSAGING_SENDER_ID',
  'EXPO_PUBLIC_FIREBASE_APP_ID'
];
const requiredRevenueCatKeys = [
  'EXPO_PUBLIC_REVENUECAT_IOS_API_KEY',
  'EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY'
];
const recommendedStoreKeys = [
  'EXPO_PUBLIC_PUBLIC_WEB_BASE_URL'
];

const results = [];

check('Node.js >= 20', getNodeMajor() >= 20, `actual: ${process.versions.node}`);

const java = getJavaVersion();
const localJava = getLocalJavaVersion();
check(
  'Java >= 21 for Firebase emulators',
  java.major >= 21 || localJava.major >= 21,
  localJava.major >= 21
    ? `local .tools JDK: ${localJava.raw.split(/\r?\n/)[0]}`
    : java.raw || 'java not found'
);

check('Root dependencies installed', existsSync(join(root, 'node_modules')), 'run npm install');
check(
  'Mobile dependencies installed',
  existsSync(join(root, 'apps', 'mobile', 'node_modules')),
  'run npm install in apps/mobile or root install scripts'
);
check(
  'Functions dependencies installed',
  existsSync(join(root, 'functions', 'node_modules')),
  'run npm run functions:install'
);
check(
  'Intro video asset exists',
  existsSync(join(root, 'public', 'assets', 'coparenting-logo-intro.mp4')),
  'expected public/assets/coparenting-logo-intro.mp4'
);
check(
  'Mobile EAS config exists',
  existsSync(join(root, 'apps', 'mobile', 'eas.json')),
  'expected apps/mobile/eas.json for development, preview, and production builds'
);
check(
  'CI workflow exists',
  existsSync(join(root, '.github', 'workflows', 'ci.yml')),
  'expected .github/workflows/ci.yml with build, test, rules, and audit gates'
);
check(
  'Store launch runbook exists',
  existsSync(join(root, 'docs', 'store-launch-runbook.md')),
  'expected docs/store-launch-runbook.md'
);
check(
  'Privacy and safety requirements exist',
  existsSync(join(root, 'docs', 'privacy-and-safety-requirements.md')),
  'expected docs/privacy-and-safety-requirements.md'
);
check(
  'Public legal pages exist',
  [
    'privacy.html',
    'terms.html',
    'delete-account.html',
    'support.html'
  ].every((file) => existsSync(join(root, 'public', 'legal', file))),
  'expected public/legal/privacy.html, terms.html, delete-account.html, and support.html'
);
warnIfLegalPagesHavePlaceholders();
check(
  'Firebase project file exists',
  existsSync(join(root, '.firebaserc')),
  'copy .firebaserc.example to .firebaserc and set real project id'
);

const env = readEnvFile(mobileEnvPath);
check('Mobile .env exists', env.exists, 'copy apps/mobile/.env.example to apps/mobile/.env');

for (const key of requiredFirebaseKeys) {
  check(`Firebase env ${key}`, Boolean(env.values[key]), 'required for real auth/firestore');
}

for (const key of requiredRevenueCatKeys) {
  check(`RevenueCat env ${key}`, Boolean(env.values[key]), 'required for native billing sandbox');
}

for (const key of recommendedStoreKeys) {
  warnIfMissingEnv(key, env.values[key], 'required before store review for legal/support links');
}

warn(
  'RevenueCat webhook secret',
  'Configure REVENUECAT_WEBHOOK_AUTH_HEADER with firebase functions:secrets:set'
);
warn(
  'Store products',
  'Create essential_monthly and plus_ia_monthly in Apple, Google, and RevenueCat sandbox'
);

printResults();

const failures = results.filter((result) => result.status === 'fail');
process.exitCode = failures.length > 0 ? 1 : 0;

function check(name, pass, detail) {
  results.push({
    name,
    detail,
    status: pass ? 'ok' : 'fail'
  });
}

function warn(name, detail) {
  results.push({
    name,
    detail,
    status: 'warn'
  });
}

function warnIfMissingEnv(name, value, detail) {
  if (!value) {
    warn(`Store env ${name}`, detail);
  }
}

function warnIfLegalPagesHavePlaceholders() {
  const legalFiles = [
    'privacy.html',
    'terms.html',
    'delete-account.html',
    'support.html'
  ];
  const hasPlaceholders = legalFiles.some((file) => {
    const path = join(root, 'public', 'legal', file);

    return existsSync(path) && readFileSync(path, 'utf8').includes('[');
  });

  if (hasPlaceholders) {
    warn(
      'Legal page placeholders',
      'Replace bracketed placeholders in public/legal/*.html before store review'
    );
  }
}

function getNodeMajor() {
  return Number(process.versions.node.split('.')[0]);
}

function getJavaVersion() {
  const result = spawnSync('java', ['-version'], {
    encoding: 'utf8'
  });
  const raw = `${result.stderr ?? ''}${result.stdout ?? ''}`.trim();
  const match = raw.match(/version "(\d+)(?:\.(\d+))?/);

  if (!match) {
    return { major: 0, raw };
  }

  const first = Number(match[1]);
  const second = Number(match[2] ?? 0);

  return {
    major: first === 1 ? second : first,
    raw
  };
}

function getLocalJavaVersion() {
  const javaPath = join(
    root,
    '.tools',
    'jdk-21',
    'bin',
    process.platform === 'win32' ? 'java.exe' : 'java'
  );

  if (!existsSync(javaPath)) {
    return {
      major: 0,
      raw: ''
    };
  }

  const result = spawnSync(javaPath, ['-version'], {
    encoding: 'utf8'
  });
  const raw = `${result.stderr ?? ''}${result.stdout ?? ''}`.trim();
  const match = raw.match(/version "(\d+)(?:\.(\d+))?/);

  if (!match) {
    return { major: 0, raw };
  }

  const first = Number(match[1]);
  const second = Number(match[2] ?? 0);

  return {
    major: first === 1 ? second : first,
    raw
  };
}

function readEnvFile(path) {
  if (!existsSync(path)) {
    return {
      exists: false,
      values: {}
    };
  }

  const values = {};
  const content = readFileSync(path, 'utf8');

  for (const line of content.split(/\r?\n/)) {
    const trimmed = line.trim();

    if (!trimmed || trimmed.startsWith('#')) {
      continue;
    }

    const separator = trimmed.indexOf('=');

    if (separator === -1) {
      continue;
    }

    const key = trimmed.slice(0, separator).trim();
    const value = trimmed.slice(separator + 1).trim();
    values[key] = value;
  }

  return {
    exists: true,
    values
  };
}

function printResults() {
  console.log('CoParenting MX doctor');
  console.log('');

  for (const result of results) {
    const marker =
      result.status === 'ok' ? 'OK' : result.status === 'warn' ? 'WARN' : 'FAIL';
    console.log(`${marker.padEnd(4)} ${result.name}`);

    if (result.detail) {
      console.log(`     ${result.detail.split(/\r?\n/)[0]}`);
    }
  }
}
