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
