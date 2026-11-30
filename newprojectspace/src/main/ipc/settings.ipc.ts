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
