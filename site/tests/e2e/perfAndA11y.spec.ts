import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import zlib from 'node:zlib';
import { expect, test, type Page } from '@playwright/test';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const DIST_JS_DIR = path.resolve(__dirname, '../../dist/static/js');
const JS_GZIP_BUDGET_BYTES = 120 * 1024;

const GITHUB_LATEST_RELEASE_URL =
  'https://api.github.com/repos/voidness-x/Cash-IO/releases/latest';

const MOCK_RELEASE_PAYLOAD = {
  tag_name: 'v3.3.0',
  published_at: '2026-05-01T12:00:00Z',
  html_url: 'https://github.com/voidness-x/Cash-IO/releases/tag/v3.3.0',
  assets: [
    {
      name: 'cash-io-v3.3.0-android.apk',
      browser_download_url:
        'https://github.com/voidness-x/Cash-IO/releases/download/v3.3.0/cash-io-v3.3.0-android.apk',
      size: 26_214_400,
      digest: `sha256:${'a'.repeat(64)}`,
    },
    {
      name: 'cash-io-v3.3.0-android-arm64.apk',
      browser_download_url:
        'https://github.com/voidness-x/Cash-IO/releases/download/v3.3.0/cash-io-v3.3.0-android-arm64.apk',
      size: 18_874_368,
      digest: `sha256:${'b'.repeat(64)}`,
    },
    {
      name: 'SHA256SUMS.txt',
      browser_download_url:
        'https://github.com/voidness-x/Cash-IO/releases/download/v3.3.0/SHA256SUMS.txt',
      size: 256,
    },
  ],
};

async function mockLatestRelease(page: Page): Promise<void> {
  await page.route(GITHUB_LATEST_RELEASE_URL, async (route) => {
    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify(MOCK_RELEASE_PAYLOAD),
    });
  });
}

function collectJsFilesRecursive(dir: string): string[] {
  if (!fs.existsSync(dir)) return [];
  const results: string[] = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const fullPath = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...collectJsFilesRecursive(fullPath));
    } else if (entry.isFile() && entry.name.endsWith('.js')) {
      results.push(fullPath);
    }
  }
  return results;
}

test.describe('Review Focus #4: prefers-reduced-motion: reduce', () => {
  test.use({ reducedMotion: 'reduce' });

  test('renders every major section at opacity 1 without scrolling and disables VaultOMark CSS spin', async ({
    page,
  }) => {
    const consoleErrors: string[] = [];
    const pageErrors: string[] = [];
    page.on('console', (msg) => {
      if (msg.type() === 'error') consoleErrors.push(msg.text());
    });
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await mockLatestRelease(page);
    await page.goto('/');

    // Assert every major section renders at computed opacity === '1' WITHOUT scrolling to trigger reveals
    const selectors = ['#top', '#demo', '#flow', '#stack', '#security', '#download', 'footer'] as const;
    for (const selector of selectors) {
      const locator = page.locator(selector);
      await expect(locator).toHaveCount(1);
      const opacity = await locator.evaluate((el) => getComputedStyle(el).opacity);
      expect(opacity, `Expected ${selector} computed opacity to be "1" without scrolling`).toBe('1');
    }

    // Assert every VaultOMark SVG has computed animationName === 'none' (no active infinite CSS spin)
    const vaultMarks = page.locator('svg.vault-o-mark');
    const markCount = await vaultMarks.count();
    expect(markCount).toBeGreaterThanOrEqual(2);
    for (let i = 0; i < markCount; i += 1) {
      const animationName = await vaultMarks.nth(i).evaluate((el) => getComputedStyle(el).animationName);
      expect(animationName, `Expected VaultOMark #${i} animationName to be "none"`).toBe('none');
    }

    // Assert smooth scrolling is disabled under reduced motion
    const scrollBehavior = await page.evaluate(
      () => getComputedStyle(document.documentElement).scrollBehavior
    );
    expect(scrollBehavior).toBe('auto');

    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });
});

test.describe('Security, Accessibility, Core Web Vitals & Bundle Budget', () => {
  test('enforces external link hygiene, landmark structure, accessible buttons, SVG favicon, and zero overflow', async ({
    page,
    viewport,
  }) => {
    const failedLocalResponses: Array<{ url: string; status: number }> = [];
    const consoleErrors: string[] = [];
    const pageErrors: string[] = [];

    page.on('response', (res) => {
      if (res.url().startsWith('http://127.0.0.1:4173') && res.status() >= 400) {
        failedLocalResponses.push({ url: res.url(), status: res.status() });
      }
    });
    page.on('console', (msg) => {
      if (msg.type() === 'error') consoleErrors.push(msg.text());
    });
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await mockLatestRelease(page);
    await page.goto('/');
    await expect(page.getByTestId('download-version')).toContainText('v3.3.0');

    // 1. Favicon SVG data URI present (eliminates /favicon.ico 404s)
    const faviconInfo = await page.evaluate(() => {
      const link = document.querySelector<HTMLLinkElement>('link[rel="icon"]');
      return link ? { type: link.getAttribute('type'), href: link.getAttribute('href') } : null;
    });
    expect(faviconInfo).not.toBeNull();
    expect(faviconInfo?.type).toBe('image/svg+xml');
    expect(faviconInfo?.href?.startsWith('data:image/svg+xml,')).toBe(true);

    // 2. Security link hygiene: every <a target="_blank"> has rel containing both noopener & noreferrer
    const blankLinkAudit = await page.evaluate(() => {
      const anchors = Array.from(document.querySelectorAll<HTMLAnchorElement>('a[target="_blank"]'));
      const invalid = anchors
        .filter((a) => {
          const tokens = (a.getAttribute('rel') ?? '')
            .split(/\s+/)
            .map((t) => t.trim().toLowerCase());
          return !tokens.includes('noopener') || !tokens.includes('noreferrer');
        })
        .map((a) => ({ href: a.getAttribute('href'), rel: a.getAttribute('rel') }));
      return { total: anchors.length, invalid };
    });
    expect(blankLinkAudit.total).toBeGreaterThanOrEqual(4);
    expect(blankLinkAudit.invalid).toEqual([]);

    // 3. Landmark & heading structure: exactly one <main>, exactly one <h1>
    await expect(page.locator('main')).toHaveCount(1);
    await expect(page.locator('h1')).toHaveCount(1);

    // 4. Zero buttons without an accessible name
    const unnamedButtons = await page.evaluate(() => {
      const buttons = Array.from(document.querySelectorAll<HTMLButtonElement>('button'));
      return buttons
        .filter((btn) => {
          const ariaLabel = btn.getAttribute('aria-label')?.trim() ?? '';
          const ariaLabelledBy = btn.getAttribute('aria-labelledby')?.trim() ?? '';
          const title = btn.getAttribute('title')?.trim() ?? '';
          const text = btn.textContent?.trim() ?? '';
          return !ariaLabel && !ariaLabelledBy && !title && !text;
        })
        .map((btn) => btn.outerHTML.slice(0, 120));
    });
    expect(unnamedButtons).toEqual([]);

    // 5. Zero horizontal overflow on desktop and mobile
    const overflow = await page.evaluate(
      () => document.documentElement.scrollWidth - window.innerWidth
    );
    expect(overflow).toBeLessThanOrEqual(0);

    // 6. On mobile (< 768px), ThemeSwitcher popover must not overlap secondary mobile nav bar
    if ((viewport?.width ?? 1440) < 768) {
      await page.getByTestId('theme-switcher-trigger').click();
      const popover = page.getByTestId('theme-switcher-popover');
      await expect(popover).toBeVisible();

      const mobileNav = page.locator('nav[aria-label="Mobile section navigation"]');
      const [navBox, popoverBox] = await Promise.all([
        mobileNav.boundingBox(),
        popover.boundingBox(),
      ]);
      expect(navBox).not.toBeNull();
      expect(popoverBox).not.toBeNull();
      expect(popoverBox!.y).toBeGreaterThanOrEqual(navBox!.y + navBox!.height);

      await page.keyboard.press('Escape');
      await expect(popover).toHaveCount(0);
    }

    expect(failedLocalResponses).toEqual([]);
    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });

  test('produces zero console or page errors across full page scroll, theme switching, and APK variant toggle', async ({
    page,
  }) => {
    const consoleErrors: string[] = [];
    const pageErrors: string[] = [];
    page.on('console', (msg) => {
      if (msg.type() === 'error') consoleErrors.push(msg.text());
    });
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await mockLatestRelease(page);
    await page.goto('/');
    await expect(page.getByTestId('download-version')).toContainText('v3.3.0');

    // Scroll through every major section
    for (const selector of ['#top', '#demo', '#flow', '#stack', '#security', '#download', 'footer']) {
      await page.locator(selector).scrollIntoViewIfNeeded();
      await expect(page.locator(selector)).toBeVisible();
    }

    // Switch theme preset + toggle light & dark modes
    await page.getByTestId('theme-switcher-trigger').click();
    await expect(page.getByTestId('theme-switcher-popover')).toBeVisible();
    await page.getByTestId('preset-btn-emerald_vault').click();
    await page.getByTestId('mode-light-btn').click();
    await page.getByTestId('mode-dark-btn').click();
    await page.keyboard.press('Escape');
    await expect(page.getByTestId('theme-switcher-popover')).toHaveCount(0);

    // Toggle APK variant in Download section
    const downloadSection = page.locator('#download');
    await downloadSection.scrollIntoViewIfNeeded();
    const arm64Btn = page.getByTestId('variant-arm64-btn');
    const universalBtn = page.getByTestId('variant-universal-btn');
    await arm64Btn.click();
    await expect(arm64Btn).toHaveAttribute('aria-pressed', 'true');
    await universalBtn.click();
    await expect(universalBtn).toHaveAttribute('aria-pressed', 'true');

    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });

  test('stays under the 120 KB gzip JavaScript bundle budget', () => {
    const jsFiles = collectJsFilesRecursive(DIST_JS_DIR);
    expect(jsFiles.length).toBeGreaterThan(0);

    let totalGzipBytes = 0;
    for (const file of jsFiles) {
      const content = fs.readFileSync(file);
      totalGzipBytes += zlib.gzipSync(content).length;
    }

    expect(
      totalGzipBytes,
      `Expected total JS gzip size (${(totalGzipBytes / 1024).toFixed(2)} KB) to be < 120 KB`
    ).toBeLessThan(JS_GZIP_BUDGET_BYTES);
  });
});
