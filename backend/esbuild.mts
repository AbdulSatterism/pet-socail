/* eslint-disable no-console */
import chalk from 'chalk';
import { build } from 'esbuild';
import { nodeExternalsPlugin } from 'esbuild-node-externals';

const startTime = performance.now();

await build({
  entryPoints: ['src/server.ts', 'src/worker.ts'],
  bundle: true,
  platform: 'node',
  target: ['node22'],
  format: 'esm',
  outdir: 'dist',
  sourcemap: true,
  alias: {
    '@': 'src',
  },
  plugins: [nodeExternalsPlugin()],
});

const endTime = performance.now();

console.log(
  `${chalk.greenBright.bold('✅ Build Complete')} ${chalk.gray(`(${endTime - startTime}ms)`)}`,
);
