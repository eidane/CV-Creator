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
