// Live cloud checks: `npm run test:live`. Separate from `npm test` so CI never calls the model.
import { defineConfig } from 'vitest/config';
import { fileURLToPath } from 'node:url';

const shared = fileURLToPath(new URL('../shared', import.meta.url));

export default defineConfig({
  resolve: { alias: { '@shared': shared } },
  test: { include: ['src/**/*.live.ts'], testTimeout: 180_000 },
});
