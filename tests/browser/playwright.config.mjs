import { defineConfig } from '@playwright/test';

// El laboratorio comparte una sola base de datos: las pruebas corren en serie.
export default defineConfig({
  testDir: './specs',
  workers: 1,
  fullyParallel: false,
  retries: 0,
  outputDir: process.env.VALK_PLAYWRIGHT_OUTPUT || 'test-results',
  timeout: 90_000,
  expect: { timeout: 20_000 },
  reporter: [['list']],
  use: {
    baseURL: (process.env.APP_BASE_URL || 'http://127.0.0.1:18081/').replace(/\/?$/, '/'),
    channel: 'chrome', // Chrome del sistema: no se descargan navegadores
    headless: true,
    acceptDownloads: true,
    trace: 'off', // Evita guardar datos de la base restaurada en trazas.
    viewport: { width: 1280, height: 800 },
  },
});
