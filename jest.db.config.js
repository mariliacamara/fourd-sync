import { defineConfig } from 'jest'

import base from './jest.config.js'

// Testes que precisam de PostgreSQL com as migrations aplicadas.
export default defineConfig({
  ...base,
  testPathIgnorePatterns: ['/node_modules/'],
  testMatch: ['<rootDir>/tests/db/**/*.spec.ts'],
  // Um arquivo de cada vez: todos partilham o mesmo banco.
  maxWorkers: 1
})
