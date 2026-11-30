
#!/usr/bin/env bash
set -euo pipefail

APP_NAME="${1:-personal-desktop-app}"

echo "Creating ${APP_NAME}..."

mkdir -p "$APP_NAME"
cd "$APP_NAME"

# Project structure
mkdir -p \
  src/main/database \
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
npm install \
  react react-dom \
  better-sqlite3 \
  drizzle-orm \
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
cat > electron.vite.config.ts <<'EOF'
import { defineConfig } from 'electron-vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  main: {},
  preload: {},
  renderer: {
    plugins: [react()]
  }
});
EOF

# Main process
cat > src/main/index.ts <<'EOF'
import { app, BrowserWindow } from 'electron';
import { join } from 'node:path';
import { initializeDatabase } from './database/connection';
import './ipc/app.ipc';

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
  initializeDatabase();
  createWindow();

  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) {
      createWindow();
    }
  });
});

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') {
    app.quit();
  }
});
EOF

# Database connection
cat > src/main/database/connection.ts <<'EOF'
import Database from 'better-sqlite3';
import { drizzle } from 'drizzle-orm/better-sqlite3';
import { app } from 'electron';
import { join } from 'node:path';

let database: Database.Database;

export function initializeDatabase() {
  const databasePath = join(
    app.getPath('userData'),
    'personal-data.sqlite'
  );

  database = new Database(databasePath);

  database.pragma('journal_mode = WAL');
  database.pragma('foreign_keys = ON');

  database.exec(`
    CREATE TABLE IF NOT EXISTS app_settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    );
  `);

  return database;
}

export function getDatabase() {
  if (!database) {
    throw new Error('Database has not been initialized');
  }

  return drizzle(database);
}
EOF

# IPC handlers
cat > src/main/ipc/app.ipc.ts <<'EOF'
import { ipcMain, app } from 'electron';

ipcMain.handle('app:get-version', () => {
  return app.getVersion();
});
EOF

# Preload bridge
cat > src/preload/index.ts <<'EOF'
import { contextBridge, ipcRenderer } from 'electron';

const desktop = {
  getVersion: (): Promise<string> =>
    ipcRenderer.invoke('app:get-version')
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

ReactDOM.createRoot(
  document.getElementById('root')!
).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);
EOF

# Main UI
cat > src/renderer/src/App.tsx <<'EOF'
import { useEffect, useState } from 'react';

export default function App() {
  const [version, setVersion] = useState('');

  useEffect(() => {
    window.desktop.getVersion().then(setVersion);
  }, []);

  return (
    <main style={{
      fontFamily: 'system-ui',
      padding: '48px',
      color: '#e5e7eb',
      background: '#111827',
      minHeight: '100vh'
    }}>
      <h1>Personal App</h1>
      <p>Your local-first desktop application.</p>
      <p>Version: {version}</p>
      <p>Everything is running locally.</p>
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

# Basic README
cat > README.md <<'EOF'
# Personal App

Local-first Electron desktop application.

## Requirements

- Node.js LTS
- npm

## Development

npm run dev

## Type checking

npm run typecheck

## Tests

npm test

## Build

npm run dist
EOF

echo ""
echo "Project created successfully!"
echo ""
echo "Next steps:"
echo "  cd ${APP_NAME}"
echo "  npm run dev"
echo ""
