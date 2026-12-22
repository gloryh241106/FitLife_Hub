import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: './tests',
  fullyParallel: false,
  workers: 1,
  reporter: 'list',
  use: { baseURL: 'http://127.0.0.1:3099', channel: process.platform === 'win32' ? 'msedge' : undefined, headless: true, locale: 'vi-VN' },
  webServer: {
    command: 'node server/index.js',
    url: 'http://127.0.0.1:3099/api/scenarios',
    reuseExistingServer: false,
    env: { DATA_MODE: 'mock', ALLOW_DB_WRITES: 'false', HOST: '127.0.0.1', PORT: '3099' },
  },
});
