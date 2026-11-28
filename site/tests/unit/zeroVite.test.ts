import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const siteRoot = resolve(dirname(fileURLToPath(import.meta.url)), '../..');

const FORBIDDEN_PACKAGES = [
  'vite',
  'vitest',
  '@sveltejs/kit',
  '@sveltejs/vite-plugin-svelte',
] as const;

const REQUIRED_PACKAGES = [
  '@rsbuild/core',
  '@rsbuild/plugin-svelte',
  'svelte',
  'gsap',
  'tailwindcss',
] as const;

interface PackageJson {
  dependencies?: Record<string, string>;
  devDependencies?: Record<string, string>;
  peerDependencies?: Record<string, string>;
  optionalDependencies?: Record<string, string>;
}

interface PackageLockJson {
  packages?: Record<string, unknown>;
}

describe('Zero-Vite dependency policy', () => {
  it('site/package.json has zero Vite packages and declares the Rsbuild + Svelte + Tailwind + GSAP stack', () => {
    const pkgPath = resolve(siteRoot, 'package.json');
    const pkg = JSON.parse(readFileSync(pkgPath, 'utf8')) as PackageJson;

    const allDeclared = new Set<string>([
      ...Object.keys(pkg.dependencies ?? {}),
      ...Object.keys(pkg.devDependencies ?? {}),
      ...Object.keys(pkg.peerDependencies ?? {}),
      ...Object.keys(pkg.optionalDependencies ?? {}),
    ]);

    for (const forbidden of FORBIDDEN_PACKAGES) {
      assert.equal(
        allDeclared.has(forbidden),
        false,
        `Forbidden Vite-ecosystem package "${forbidden}" must not appear in site/package.json`
      );
    }

    const coreDeclared = new Set<string>([
      ...Object.keys(pkg.dependencies ?? {}),
      ...Object.keys(pkg.devDependencies ?? {}),
    ]);

    for (const required of REQUIRED_PACKAGES) {
      assert.equal(
        coreDeclared.has(required),
        true,
        `Required package "${required}" must be declared in site/package.json`
      );
    }
  });

  it('site/package-lock.json contains zero resolved Vite packages', () => {
    const lockPath = resolve(siteRoot, 'package-lock.json');
    const lock = JSON.parse(readFileSync(lockPath, 'utf8')) as PackageLockJson;
    const resolvedKeys = Object.keys(lock.packages ?? {});

    assert.ok(
      resolvedKeys.length > 0,
      'site/package-lock.json must contain resolved packages'
    );

    for (const forbidden of FORBIDDEN_PACKAGES) {
      const directKey = `node_modules/${forbidden}`;
      const nestedSuffix = `/node_modules/${forbidden}`;
      const matches = resolvedKeys.filter(
        (key) => key === directKey || key.endsWith(nestedSuffix)
      );

      assert.deepEqual(
        matches,
        [],
        `Forbidden Vite-ecosystem package "${forbidden}" must not be resolved in site/package-lock.json (found: ${matches.join(', ')})`
      );
    }
  });
});
