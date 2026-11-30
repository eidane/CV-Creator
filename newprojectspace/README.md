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
