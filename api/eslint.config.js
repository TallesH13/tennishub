// @ts-check
import js from '@eslint/js';
import prettier from 'eslint-config-prettier';
import tseslint from 'typescript-eslint';

export default tseslint.config(
  { ignores: ['dist/', 'coverage/', 'node_modules/'] },
  js.configs.recommended,
  ...tseslint.configs.recommended,
  {
    rules: {
      '@typescript-eslint/no-unused-vars': ['error', { argsIgnorePattern: '^_' }],
      '@typescript-eslint/consistent-type-imports': 'error',
      eqeqeq: ['error', 'always'],
      'no-console': ['warn', { allow: ['error'] }],
    },
  },
  {
    // Scripts de linha de comando: o console é a saída para quem roda.
    files: [
      'src/db/migrate.ts',
      'src/db/seed.ts',
      'src/db/maintenance.ts',
      'src/demo.ts',
      'src/server.ts',
    ],
    rules: { 'no-console': 'off' },
  },
  prettier,
);
