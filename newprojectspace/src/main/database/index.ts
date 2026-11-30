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
