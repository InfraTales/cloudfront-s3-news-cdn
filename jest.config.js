export default {
  testEnvironment: 'node',
  testMatch: ['**/*.test.mjs'],
  transform: {},
  moduleFileExtensions: ['mjs', 'js', 'json'],
  verbose: true,
  collectCoverageFrom: [
    'src/**/*.mjs',
    '!src/main.mjs',
  ],
  coverageDirectory: 'coverage',
  coverageReporters: ['text', 'lcov', 'html'],
};
