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
