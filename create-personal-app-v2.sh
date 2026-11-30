#!/usr/bin/env bash
#
# Electron + React + SQLite scaffold (2026 edition) with a swappable database layer.
#
# Fixes baked in compared to the naive boilerplate:
#   1. postinstall hook runs @electron/rebuild so better-sqlite3 is compiled
#      against Electron's Node ABI (avoids NODE_MODULE_VERSION mismatch).
#   2. better-sqlite3 is marked external in the electron-vite MAIN build
#      (Vite cannot bundle native .node binaries).
#   3. electron-builder config uses asarUnpack for better-sqlite3
#      (native binaries cannot execute from inside an ASAR archive).
#   4. Database access goes through a thin driver interface so the engine
#      can be swapped later (e.g. SQLCipher, node:sqlite, Postgres) without
#      touching IPC handlers or UI code.
#
# Run with bash (Git Bash / WSL on Windows). Make sure the file has Unix
# line endings:  sed -i 's/\r$//' setup.sh && bash setup.sh
#
set -euo pipefail

APP_NAME="${1:-personal-desktop-app}"

echo "Creating ${APP_NAME}..."

mkdir -p "$APP_NAME"
cd "$APP_NAME"

# Project structure
mkdir -p \
  src/main/database/drivers \
  src/main/database/repositories \
  src/main/ipc \
  src/main/services \
  src/main/security \
  src/main/backup \
  src/preload \
  src/renderer/src/components \
  src/renderer/src/features/dashboard \
  src/renderer/src/features/settings \
  src/renderer/src/layouts \
  src/renderer/src/stores \
  src/renderer/src/lib \
  src/renderer/src/types

# Initialize project
npm init -y

# Runtime dependencies
# NOTE: drizzle-orm deliberately omitted. Its CLI tooling runs under system
# Node and triggers repeated native-module rebuilds that fight with the
# Electron rebuild. Add it later on top of the driver layer if wanted.
npm install \
  react react-dom \
  better-sqlite3 \
  zod \
  zustand

# Development dependencies
npm install -D \
  electron \
  electron-vite \
  vite \
  @vitejs/plugin-react \
  typescript \
  @types/node \
  @types/react \
  @types/react-dom \
  @types/better-sqlite3 \
  @electron/rebuild \
  electron-builder \
  vitest

# Package configuration
node --input-type=module <<'NODE'
import fs from 'node:fs';

const pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));

pkg.name = 'personal-desktop-app';
pkg.version = '0.1.0';
pkg.private = true;
pkg.type = 'module';
pkg.main = 'dist/main/index.js';

pkg.scripts = {
  postinstall: 'electron-rebuild -f -w better-sqlite3',
  dev: 'electron-vite dev',
  build: 'electron-vite build',
  preview: 'electron-vite preview',
  typecheck: 'tsc --noEmit',
  test: 'vitest run',
  'test:watch': 'vitest',
  dist: 'npm run build && electron-builder',
  'dist:win': 'npm run build && electron-builder --win',
  'dist:mac': 'npm run build && electron-builder --mac',
  'dist:linux': 'npm run build && electron-builder --linux'
};

pkg.build = {
  appId: 'com.example.personalapp',
  productName: 'Personal App',
  directories: { output: 'release' },
  files: ['dist/**/*', 'package.json'],
  asar: true,
  // Critical: native binaries cannot execute from inside an ASAR archive.
  asarUnpack: ['**/node_modules/better-sqlite3/**'],
  npmRebuild: true,
  win: { target: ['nsis'] },
  mac: { target: ['dmg'] },
  linux: { target: ['AppImage', 'deb'] }
};

fs.writeFileSync('package.json', JSON.stringify(pkg, null, 2) + '\n');
NODE

# TypeScript configuration
cat > tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ESNext",
    "moduleResolution": "Bundler",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "noEmit": true,
    "jsx": "react-jsx",
    "types": ["node", "vite/client"],
    "baseUrl": "."
  },
  "include": ["src/**/*.ts", "src/**/*.tsx", "electron.vite.config.ts"]
}
EOF

# Electron Vite configuration
# FIX: better-sqlite3 must be external in the MAIN build only. Vite/Rollup
# cannot bundle native .node binaries — the import must remain so Node
# resolves it from node_modules at runtime.
cat > electron.vite.config.ts <<'EOF'
import { defineConfig } from 'electron-vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  main: {
    build: {
      rollupOptions: {
        external: ['better-sqlite3']
      }
    }
  },
  preload: {},
  renderer: {
    plugins: [react()]
  }
});
EOF

# ---------------------------------------------------------------------------
# Swappable database layer
# ---------------------------------------------------------------------------

# Driver interface — the contract every engine implementation fulfils.
cat > src/main/database/types.ts <<'EOF'
export interface RunResult {
  changes: number;
  lastInsertRowid: number | bigint;
}

export interface PreparedStatement {
  run(...params: unknown[]): RunResult;
  get(...params: unknown[]): unknown;
  all(...params: unknown[]): unknown[];
}

/**
 * The only interface the rest of the app is allowed to know about.
 * Swapping engines means writing one new file and registering it —
 * repositories, IPC handlers and UI stay untouched.
 */
export interface DatabaseDriver {
  readonly name: string;
  prepare(sql: string): PreparedStatement;
  exec(sql: string): void;
  transaction<T>(fn: () => T): T;
  close(): void;
}
EOF

# Migrations — simple versioned schema runner, engine-agnostic.
cat > src/main/database/migrations.ts <<'EOF'
import type { DatabaseDriver } from './types';

/**
 * Ordered, append-only list of migrations. Never edit an entry that has
 * shipped — always add a new one at the end.
 *
 * Note: the SQL below is SQLite-flavoured. When swapping to another engine
 * (Postgres, etc.) either adapt the statements here or give each driver its
 * own migration list keyed by dialect.
 */
const MIGRATIONS: { id: number; sql: string }[] = [
  {
    id: 1,
    sql: `
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    `
  }
];

export function runMigrations(db: DatabaseDriver): void {
  db.exec(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      id INTEGER PRIMARY KEY,
      applied_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
    );
  `);

  const applied = new Set(
    (db.prepare('SELECT id FROM schema_migrations').all() as { id: number }[])
      .map((row) => row.id)
  );

  for (const migration of MIGRATIONS) {
    if (applied.has(migration.id)) continue;
    db.transaction(() => {
      db.exec(migration.sql);
      db.prepare('INSERT INTO schema_migrations (id) VALUES (?)').run(migration.id);
    })();
  }
}
EOF

# Driver #1: better-sqlite3 (current engine)
cat > src/main/database/drivers/sqlite-driver.ts <<'EOF'
import Database from 'better-sqlite3';
import { join } from 'node:path';
import { app } from 'electron';
import type { DatabaseDriver, PreparedStatement, RunResult } from '../types';

export function createSqliteDriver(): DatabaseDriver {
  const db = new Database(join(app.getPath('userData'), 'personal-data.sqlite'));

  db.pragma('journal_mode = WAL');
  db.pragma('foreign_keys = ON');

  const wrap = (stmt: Database.Statement): PreparedStatement => ({
    run: (...params: unknown[]) => stmt.run(...(params as never[])) as RunResult,
    get: (...params: unknown[]) => stmt.get(...(params as never[])),
    all: (...params: unknown[]) => stmt.all(...(params as never[]))
  });

  return {
    name: 'better-sqlite3',
    prepare: (sql) => wrap(db.prepare(sql)),
    exec: (sql) => db.exec(sql),
    transaction: <T,>(fn: () => T): T => db.transaction(fn)(),
    close: () => db.close()
  };
}
EOF

# Future drivers register here. Examples for later:
#  - SQLCipher: subclass this file, open with PRAGMA key after connecting,
#    register as 'sqlcipher' and flip ACTIVE_DRIVER.
#  - node:sqlite: zero native-rebuild option; implement the same interface.
#  - Postgres / remote sync: implement over pg or a REST client, keep the
#    same prepare/exec/transaction surface (adjust migrations per dialect).
cat > src/main/database/drivers/driver-registry.ts <<'EOF'
import type { DatabaseDriver } from '../types';
import { createSqliteDriver } from './sqlite-driver';

// Register every driver factory here. One entry per engine implementation.
const DRIVER_FACTORIES: Record<string, () => DatabaseDriver> = {
  'better-sqlite3': createSqliteDriver
};

// Flip this single line to switch engines app-wide.
export const ACTIVE_DRIVER = 'better-sqlite3' as keyof typeof DRIVER_FACTORIES;

export function createActiveDriver(): DatabaseDriver {
  const factory = DRIVER_FACTORIES[ACTIVE_DRIVER];
  if (!factory) {
    throw new Error(`Unknown database driver: ${String(ACTIVE_DRIVER)}`);
  }
  return factory();
}
EOF

# Database facade — the only entry point the rest of the app touches.
cat > src/main/database/index.ts <<'EOF'
import { createActiveDriver } from './drivers/driver-registry';
import { runMigrations } from './migrations';
import type { DatabaseDriver } from './types';

export type { DatabaseDriver } from './types';

let instance: DatabaseDriver | null = null;

export function getDatabase(): DatabaseDriver {
  if (!instance) {
    instance = createActiveDriver();
    runMigrations(instance);
  }
  return instance;
}

export function closeDatabase(): void {
  instance?.close();
  instance = null;
}
EOF

# Template for adding a future driver (kept so the pattern is discoverable)
cat > src/main/database/drivers/_template.ts <<'EOF'
// Copy this file to e.g. `sqlcipher-driver.ts`, implement createXDriver():
// open the connection, apply engine-specific pragmas/credentials, then
// return an object satisfying the DatabaseDriver interface from ../types.
// Finally register it in driver-registry.ts and flip ACTIVE_DRIVER.
export {};
EOF

# Example repository — business logic only ever sees DatabaseDriver.
cat > src/main/database/repositories/settings.repository.ts <<'EOF'
import { getDatabase } from '../index';

export function getSetting(key: string): string | null {
  const row = getDatabase()
    .prepare('SELECT value FROM app_settings WHERE key = ?')
    .get(key) as { value: string } | undefined;
  return row?.value ?? null;
}

export function setSetting(key: string, value: string): void {
  getDatabase()
    .prepare(
      'INSERT INTO app_settings (key, value) VALUES (?, ?) ' +
      'ON CONFLICT(key) DO UPDATE SET value = excluded.value'
    )
    .run(key, value);
}
EOF

# Main process entry
cat > src/main/index.ts <<'EOF'
import { app, BrowserWindow } from 'electron';
import { join } from 'node:path';
import { getDatabase, closeDatabase } from './database';
import './ipc/app.ipc';
import './ipc/settings.ipc';

function createWindow() {
  const window = new BrowserWindow({
    width: 1400,
    height: 900,
    minWidth: 900,
    minHeight: 600,
    webPreferences: {
      preload: join(__dirname, '../preload/index.js'),
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true
    }
  });

  if (process.env.ELECTRON_RENDERER_URL) {
    window.loadURL(process.env.ELECTRON_RENDERER_URL);
  } else {
    window.loadFile(join(__dirname, '../renderer/index.html'));
  }
}

app.whenReady().then(() => {
  getDatabase(); // opens connection and runs migrations
  createWindow();

  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) {
      createWindow();
    }
  });
});

app.on('window-all-closed', () => {
  closeDatabase();
  if (process.platform !== 'darwin') {
    app.quit();
  }
});
EOF

# IPC handlers
cat > src/main/ipc/app.ipc.ts <<'EOF'
import { ipcMain, app } from 'electron';

ipcMain.handle('app:get-version', () => {
  return app.getVersion();
});
EOF

cat > src/main/ipc/settings.ipc.ts <<'EOF'
import { ipcMain } from 'electron';
import { getSetting, setSetting } from '../database/repositories/settings.repository';

ipcMain.handle('settings:get', (_event, key: unknown) => {
  if (typeof key !== 'string' || key.length === 0 || key.length > 128) {
    throw new Error('Invalid setting key');
  }
  return getSetting(key);
});

ipcMain.handle('settings:set', (_event, key: unknown, value: unknown) => {
  if (typeof key !== 'string' || key.length === 0 || key.length > 128) {
    throw new Error('Invalid setting key');
  }
  if (typeof value !== 'string' || value.length > 4096) {
    throw new Error('Invalid setting value');
  }
  setSetting(key, value);
  return true;
});
EOF

# Preload bridge — narrow, typed surface only
cat > src/preload/index.ts <<'EOF'
import { contextBridge, ipcRenderer } from 'electron';

const desktop = {
  getVersion: (): Promise<string> => ipcRenderer.invoke('app:get-version'),
  getSetting: (key: string): Promise<string | null> =>
    ipcRenderer.invoke('settings:get', key),
  setSetting: (key: string, value: string): Promise<boolean> =>
    ipcRenderer.invoke('settings:set', key, value)
};

contextBridge.exposeInMainWorld('desktop', desktop);
EOF

# Renderer HTML
cat > src/renderer/index.html <<'EOF'
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Personal App</title>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
EOF

# Renderer entry
cat > src/renderer/src/main.tsx <<'EOF'
import React from 'react';
import ReactDOM from 'react-dom/client';
import App from './App';

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);
EOF

# Main UI — includes a persisted counter to prove the DB round-trip works
cat > src/renderer/src/App.tsx <<'EOF'
import { useEffect, useState } from 'react';

export default function App() {
  const [version, setVersion] = useState('');
  const [count, setCount] = useState<number>(0);

  useEffect(() => {
    window.desktop.getVersion().then(setVersion);
    window.desktop.getSetting('launch_count').then((raw) => {
      setCount(raw ? parseInt(raw, 10) : 0);
    });
  }, []);

  async function increment() {
    const next = count + 1;
    setCount(next);
    await window.desktop.setSetting('launch_count', String(next));
  }

  return (
    <main style={{
      fontFamily: 'system-ui',
      padding: '48px',
      color: '#e5e7eb',
      background: '#111827',
      minHeight: '100vh'
    }}>
      <h1>Personal App</h1>
      <p>Version: {version}</p>
      <p>Persisted counter (stored in SQLite via IPC): {count}</p>
      <button onClick={increment}>Increment</button>
    </main>
  );
}
EOF

# Renderer type declarations
cat > src/renderer/src/types/global.d.ts <<'EOF'
export {};

declare global {
  interface Window {
    desktop: {
      getVersion: () => Promise<string>;
      getSetting: (key: string) => Promise<string | null>;
      setSetting: (key: string, value: string) => Promise<boolean>;
    };
  }
}
EOF

# Git ignore
cat > .gitignore <<'EOF'
node_modules/
dist/
release/
*.sqlite
*.sqlite-shm
*.sqlite-wal
.env
.DS_Store
EOF

# README with the driver-swap instructions
cat > README.md <<'EOF'
# Personal App

Local-first Electron desktop application (electron-vite + React + TypeScript).

## Requirements

- Node.js 20 LTS or newer
- On Windows: Visual Studio Build Tools (C++ workload) for native modules
- On Linux: build-essential and python3

## Development

    npm install   # postinstall hook rebuilds better-sqlite3 for Electron
    npm run dev

## Type checking / tests

    npm run typecheck
    npm test

## Build

    npm run dist

## Swapping the database engine

All data access goes through `src/main/database/types.ts` (DatabaseDriver).
To switch engines later (e.g. SQLCipher for encryption at rest):

1. Add `src/main/database/drivers/<engine>-driver.ts` implementing the
   DatabaseDriver interface (see `_template.ts`).
2. Register it in `drivers/driver-registry.ts`.
3. Flip `ACTIVE_DRIVER` in `driver-registry.ts`.

Repositories, IPC handlers and the UI never import better-sqlite3 directly,
so nothing else changes. Note the migration SQL in `migrations.ts` is
SQLite-flavoured; a non-SQLite engine will need its own migration list.
EOF

echo ""
echo "Project created successfully!"
echo ""
echo "Next steps:"
echo "  cd ${APP_NAME}"
echo "  npm install        # postinstall rebuilds better-sqlite3 for Electron"
echo "  npm run dev"
echo ""
