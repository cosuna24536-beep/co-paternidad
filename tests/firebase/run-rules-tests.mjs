const ignoredPermissionLog = /PERMISSION_DENIED|storage\/unauthorized/;
const originalConsoleError = console.error;
const originalConsoleWarn = console.warn;

console.error = (...args) => {
  if (args.some((arg) => typeof arg === 'string' && ignoredPermissionLog.test(arg))) {
    return;
  }

  originalConsoleError(...args);
};

console.warn = (...args) => {
  if (args.some((arg) => typeof arg === 'string' && ignoredPermissionLog.test(arg))) {
    return;
  }

  originalConsoleWarn(...args);
};

import './firestore.rules.test.mjs';
import './storage.rules.test.mjs';
