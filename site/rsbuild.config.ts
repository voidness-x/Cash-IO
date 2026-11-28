import { defineConfig } from '@rsbuild/core';
import { pluginSvelte } from '@rsbuild/plugin-svelte';

export default defineConfig({
  plugins: [pluginSvelte()],
  html: {
    template: './index.html',
  },
  source: {
    entry: {
      index: './src/index.ts',
    },
  },
  performance: {
    chunkSplit: {
      strategy: 'split-by-experience',
    },
  },
  tools: {
    rspack: {
      module: {
        rules: [
          {
            // Svelte 5's internal client/shared modules are pure and tree-shakeable,
            // while side-effectful entrypoints live outside (init-operations, disclose-version, flags).
            test: /[\\/]node_modules[\\/]svelte[\\/]src[\\/]internal[\\/](client|shared)[\\/]/,
            sideEffects: false,
          },
        ],
      },
    },
  },
});
