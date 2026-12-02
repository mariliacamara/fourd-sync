import { defineConfig } from 'jest'

export default defineConfig({
  setupFiles: ['<rootDir>/tests/env.ts'],
  // Testes de banco correm à parte (npm run test:db), com PostgreSQL real.
  testPathIgnorePatterns: ['/node_modules/', '<rootDir>/tests/db/'],
  setupFilesAfterEnv: ['<rootDir>/tests/setup.ts'],
  collectCoverageFrom: [],
  coverageThreshold: {
    global: {
      branches: 100,
      functions: 100,
      lines: 100,
      statements: 100
    }
  },
  transform: {
    '^.+\\.(t|j)sx?$': '@swc/jest'
  },
  moduleNameMapper: {
    '^((?:\\.{1,2}/.*)\\.js|#/.+)$': '$1'
  }
})
