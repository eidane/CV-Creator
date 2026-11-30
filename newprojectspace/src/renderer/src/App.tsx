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
