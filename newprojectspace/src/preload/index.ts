import { contextBridge, ipcRenderer } from 'electron';

const desktop = {
  getVersion: (): Promise<string> => ipcRenderer.invoke('app:get-version'),
  getSetting: (key: string): Promise<string | null> =>
    ipcRenderer.invoke('settings:get', key),
  setSetting: (key: string, value: string): Promise<boolean> =>
    ipcRenderer.invoke('settings:set', key, value)
};

contextBridge.exposeInMainWorld('desktop', desktop);
