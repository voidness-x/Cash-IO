import { expect, test, type Page } from '@playwright/test';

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
  await page.route('https://fonts.googleapis.com/**', async (route) => {
    await route.fulfill({ status: 200, contentType: 'text/css', body: '' });
  });
  await page.route(GITHUB_LATEST_RELEASE_URL, async (route) => {
    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify(MOCK_RELEASE_PAYLOAD),
    });
  });
}

async function readRootCssVar(page: Page, varName: string): Promise<string> {
  return page.evaluate((name) => {
    return getComputedStyle(document.documentElement).getPropertyValue(name).trim();
  }, varName);
}

test.describe('Cash-IO Hero Section, Navbar & 8-Preset Theme Switcher', () => {
  test.beforeEach(async ({ page }) => {
    await mockLatestRelease(page);
  });

  test('defaults to Lavender Obsidian, hides blinking release pill, renders floating pill navbar that compresses on scroll, and shows clean CTAs', async ({
    page,
  }) => {
    await page.goto('/');

    await expect.poll(() => readRootCssVar(page, '--bg-primary')).toBe('#0B0F17');
    await expect.poll(() => readRootCssVar(page, '--accent')).toBe('#9D8DF1');

    await expect(page.getByText('CASH-IO').first()).toBeVisible();

    // Blinking v3.3.0 pill above Cash-IO logo is removed
    await expect(page.getByTestId('hero-release-pill')).toHaveCount(0);

    // Floating pill navbar starts uncompressed and compresses cleanly on real mouse wheel scroll
    const navbar = page.getByTestId('floating-navbar');
    await expect(navbar).toHaveAttribute('data-compressed', 'false');
    await page.mouse.wheel(0, 360);
    await expect.poll(() => page.evaluate(() => window.scrollY)).toBeGreaterThan(240);
    await expect(navbar).toHaveAttribute('data-compressed', 'true');
    await page.evaluate(() => window.scrollTo(0, 0));

    const downloadCta = page.getByTestId('hero-download-cta');
    await expect(downloadCta).toBeVisible();
    await expect(downloadCta).toHaveAttribute('href', '#download');

    const demoCta = page.getByTestId('hero-demo-cta');
    await expect(demoCta).toBeVisible();
    await expect(demoCta).toHaveAttribute('href', '#demo');
  });

  test('opening theme-switcher-trigger and selecting Emerald Vault updates --accent to #10B981 and persists across reload', async ({
    page,
  }) => {
    await page.goto('/');

    const trigger = page.getByTestId('theme-switcher-trigger');
    await expect(trigger).toBeVisible();
    await expect(trigger).toHaveAttribute('aria-expanded', 'false');
    await expect(trigger).toHaveAttribute('aria-haspopup', 'dialog');

    await trigger.click();

    await expect(trigger).toHaveAttribute('aria-expanded', 'true');
    const popover = page.getByTestId('theme-switcher-popover');
    await expect(popover).toBeVisible();

    const emeraldBtn = page.getByTestId('preset-btn-emerald_vault');
    await expect(emeraldBtn).toBeVisible();
    await emeraldBtn.click();

    await expect.poll(() => readRootCssVar(page, '--accent')).toBe('#10B981');

    await page.reload();

    await expect.poll(() => readRootCssVar(page, '--accent')).toBe('#10B981');
  });

  test('clicking mode-light-btn updates --bg-primary to #EAEAEA and Escape closes popover cleanly', async ({
    page,
  }) => {
    await page.goto('/');

    const trigger = page.getByTestId('theme-switcher-trigger');
    await trigger.click();

    const popover = page.getByTestId('theme-switcher-popover');
    await expect(popover).toBeVisible();

    const lightBtn = page.getByTestId('mode-light-btn');
    await expect(lightBtn).toBeVisible();
    await lightBtn.click();

    await expect.poll(() => readRootCssVar(page, '--bg-primary')).toBe('#EAEAEA');

    await page.keyboard.press('Escape');
    await expect(popover).toHaveCount(0);
    await expect(trigger).toHaveAttribute('aria-expanded', 'false');
  });

  test('renders navbar, hero, and theme interactions with zero console or page errors', async ({
    page,
  }) => {
    const consoleErrors: string[] = [];
    const pageErrors: string[] = [];

    page.on('console', (msg) => {
      if (msg.type() === 'error') {
        consoleErrors.push(msg.text());
      }
    });
    page.on('pageerror', (err) => {
      pageErrors.push(err.message);
    });

    await page.goto('/');
    await expect(page.getByTestId('hero-download-cta')).toBeVisible();

    const trigger = page.getByTestId('theme-switcher-trigger');
    await trigger.click();
    await expect(page.getByTestId('theme-switcher-popover')).toBeVisible();
    await page.getByTestId('preset-btn-ocean_sapphire').click();
    await expect.poll(() => readRootCssVar(page, '--accent')).toBe('#3B82F6');
    await page.getByTestId('mode-light-btn').click();
    await expect.poll(() => readRootCssVar(page, '--bg-primary')).toBe('#EAEAEA');
    await page.getByTestId('mode-dark-btn').click();
    await expect.poll(() => readRootCssVar(page, '--bg-primary')).toBe('#0F172A');
    await page.keyboard.press('Escape');
    await expect(page.getByTestId('theme-switcher-popover')).toHaveCount(0);

    const hasHorizontalOverflow = await page.evaluate(
      () => document.documentElement.scrollWidth > window.innerWidth
    );
    expect(hasHorizontalOverflow).toBe(false);
    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });
});
