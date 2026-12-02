import { defineConfig } from 'vitest/config';

// Localmente, a TEST_DATABASE_URL fica no api/.env (fora do Git).
try {
  process.loadEnvFile('.env');
} catch {
  // sem .env: usa as variáveis já definidas (é o caso do CI)
}

export default defineConfig({
  test: {
    testTimeout: 20_000,
    hookTimeout: 30_000,
    // Os testes de integração compartilham o mesmo banco: um arquivo por vez.
    fileParallelism: false,
    // npm run test:coverage (#30). Os pontos de entrada de linha de comando
    // (servidor e demonstração) só rodam fora dos testes.
    coverage: {
      provider: 'v8',
      include: ['src/**/*.ts'],
      exclude: ['src/server.ts', 'src/start.ts', 'src/demo.ts'],
      reporter: ['text-summary', 'text', 'lcov', 'html'],
      reportsDirectory: 'coverage',
      thresholds: { lines: 80, statements: 80, functions: 80, branches: 75 },
    },
    projects: [
      {
        extends: true,
        test: {
          name: 'unit',
          include: ['test/unit/**/*.test.ts'],
        },
      },
      {
        extends: true,
        test: {
          name: 'integration',
          include: ['test/integration/**/*.test.ts'],
          globalSetup: ['test/setup/global-setup.ts'],
        },
      },
    ],
  },
});
