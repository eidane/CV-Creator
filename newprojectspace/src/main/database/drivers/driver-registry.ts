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
