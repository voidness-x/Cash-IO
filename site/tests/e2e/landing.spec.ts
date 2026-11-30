import { expect, test, type Page } from '@playwright/test';

const GITHUB_LATEST_RELEASE_URL =
  'https://api.github.com/repos/voidness-x/Cash-IO/releases/latest';
const FALLBACK_RELEASE_URL =
  'https://github.com/voidness-x/Cash-IO/releases/latest';

const UNIVERSAL_SHA256 = 'a'.repeat(64);
const ARM64_SHA256 = 'b'.repeat(64);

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
      digest: `sha256:${UNIVERSAL_SHA256}`,
    },
    {
      name: 'cash-io-v3.3.0-android-arm64.apk',
      browser_download_url:
        'https://github.com/voidness-x/Cash-IO/releases/download/v3.3.0/cash-io-v3.3.0-android-arm64.apk',
      size: 18_874_368,
      digest: `sha256:${ARM64_SHA256}`,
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

test.describe('Cash-IO Full Landing Page (Showcase, Stack, Security, Download & Footer)', () => {
  test('renders 5-tool tech stack, security architecture, 5 demo chapters with sync, and hardened footer links', async ({
    page,
    viewport,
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

    await mockLatestRelease(page);
    await page.goto('/');

    // 0. Original Cash-IO Local Data Architecture (#flow) renders interactive scenarios & vault layers
    const flowSection = page.locator('#flow');
    await flowSection.scrollIntoViewIfNeeded();
    await expect(flowSection).toBeVisible();
    await expect(page.getByTestId('cashio-flow-diagram')).toBeVisible();
    await expect(flowSection).toContainText('cashio_core Enclave');
    await expect(flowSection).toContainText('SQLite Atomic Ledger');
    await expect(flowSection).toContainText('Encrypted .cashio.bak');

    await page.getByTestId('flow-scenario-receipt').click();
    await expect(flowSection).toContainText('.bin Sealed');

    // 1. Tech Stack section (#stack) shows 6 separated boxed cards with cursor spotlight (monochrome -> color)
    const stackSection = page.locator('#stack');
    await stackSection.scrollIntoViewIfNeeded();
    await expect(stackSection).toBeVisible();
    for (const tool of ['Flutter', 'Dart', 'Rust', 'SQLite', 'Shorebird', 'GitHub Actions']) {
      await expect(stackSection).toContainText(tool);
    }

    const spotlightGrid = page.getByTestId('tech-spotlight-grid');
    const rustCard = page.getByTestId('tech-logo-card-rust');
    const rustLogo = rustCard.locator('svg.tech-brand-svg');
    await expect(rustCard.locator('..')).toHaveClass(/is-revealed/);
    await page.mouse.move(4, 4);
    await expect
      .poll(() => rustLogo.evaluate((el) => getComputedStyle(el).filter))
      .toContain('grayscale(1)');
    await rustCard.hover();
    await expect(spotlightGrid).toHaveAttribute('data-lit', '');
    await expect
      .poll(() => rustLogo.evaluate((el) => getComputedStyle(el).filter))
      .not.toContain('grayscale(1)');

    // 2. Security section (#security) shows core cryptographic & accounting guarantees and fades cards in
    const securitySection = page.locator('#security');
    await securitySection.scrollIntoViewIfNeeded();
    await expect(securitySection).toBeVisible();
    await expect(securitySection).toContainText('Σ postings = 0');
    await expect(securitySection).toContainText('BIP-39');
    await expect(securitySection).toContainText(/5-strike/i);
    await expect(securitySection).toContainText('.cashio.bak');
    await expect(page.getByTestId('security-card-ota-snapshots')).toHaveClass(/is-revealed/);

    // 3. Phone Showcase (#demo) shows 5 chapters and syncs phone mockup on click
    const demoSection = page.locator('#demo');
    await demoSection.scrollIntoViewIfNeeded();
    await expect(demoSection).toBeVisible();

    const chapterIds = ['home', 'wallets', 'budgets', 'insights', 'settings'] as const;
    const isDesktop = (viewport?.width ?? 1440) >= 1024;
    const chapterPrefix = isDesktop ? 'chapter-card' : 'chapter-pill';

    for (const id of chapterIds) {
      await expect(page.getByTestId(`${chapterPrefix}-${id}`)).toBeVisible();
    }

    const tablist = page.getByRole('tablist', { name: /cash-io navigation/i });
    await page.getByTestId(`${chapterPrefix}-wallets`).click();
    await expect(tablist.getByRole('tab', { name: 'Wallets' })).toHaveAttribute(
      'aria-selected',
      'true'
    );

    await page.getByTestId(`${chapterPrefix}-insights`).click();
    await expect(tablist.getByRole('tab', { name: 'Insights' })).toHaveAttribute(
      'aria-selected',
      'true'
    );

    // 4. Footer checks & external link rel hardening
    const footer = page.locator('footer');
    await footer.scrollIntoViewIfNeeded();
    await expect(footer).toBeVisible();
    await expect(footer).toContainText(/MIT/i);
    await expect(footer).toContainText(/zero[- ]telemetry/i);
    await expect(
      footer.locator('a[href="https://github.com/voidness-x/Cash-IO"]')
    ).toBeVisible();
    await expect(
      footer.locator('a[href="https://github.com/voidness-x/Cash-IO/blob/main/SECURITY.md"]')
    ).toBeVisible();

    const unsafeBlankLinks = await page.evaluate(() => {
      const anchors = Array.from(document.querySelectorAll('a[target="_blank"]'));
      return anchors
        .filter((a) => {
          const relTokens = (a.getAttribute('rel') ?? '')
            .split(/\s+/)
            .map((t) => t.trim().toLowerCase());
          return !relTokens.includes('noopener') || !relTokens.includes('noreferrer');
        })
        .map((a) => a.getAttribute('href'));
    });
    expect(unsafeBlankLinks).toEqual([]);

    const hasHorizontalOverflow = await page.evaluate(
      () => document.documentElement.scrollWidth > window.innerWidth
    );
    expect(hasHorizontalOverflow).toBe(false);
    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });

  test('defaults download hub to Universal APK and toggles cleanly to ARM64 Slim APK with SHA-256 and checksums link', async ({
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

    await mockLatestRelease(page);
    await page.goto('/');

    const downloadSection = page.locator('#download');
    await downloadSection.scrollIntoViewIfNeeded();
    await expect(downloadSection).toBeVisible();

    const version = page.getByTestId('download-version');
    const size = page.getByTestId('download-size');
    const apkBtn = page.getByTestId('download-apk-btn');
    const sha256El = page.getByTestId('download-sha256');
    const copyBtn = page.getByTestId('copy-sha256-btn');
    const checksumsLink = page.getByTestId('checksums-link');
    const universalBtn = page.getByTestId('variant-universal-btn');
    const arm64Btn = page.getByTestId('variant-arm64-btn');

    // Default: Universal APK
    await expect(version).toContainText('v3.3.0');
    await expect(universalBtn).toHaveAttribute('aria-pressed', 'true');
    await expect(arm64Btn).toHaveAttribute('aria-pressed', 'false');
    await expect(apkBtn).toHaveAttribute(
      'href',
      'https://github.com/voidness-x/Cash-IO/releases/download/v3.3.0/cash-io-v3.3.0-android.apk'
    );
    await expect(size).toContainText('25.0 MB');
    await expect(sha256El).toContainText(UNIVERSAL_SHA256);
    await expect(copyBtn).toBeVisible();
    await expect(checksumsLink).toHaveAttribute(
      'href',
      'https://github.com/voidness-x/Cash-IO/releases/download/v3.3.0/SHA256SUMS.txt'
    );

    // Toggle to ARM64 Slim APK
    await arm64Btn.click();
    await expect(arm64Btn).toHaveAttribute('aria-pressed', 'true');
    await expect(universalBtn).toHaveAttribute('aria-pressed', 'false');
    await expect(apkBtn).toHaveAttribute(
      'href',
      'https://github.com/voidness-x/Cash-IO/releases/download/v3.3.0/cash-io-v3.3.0-android-arm64.apk'
    );
    await expect(size).toContainText('18.0 MB');
    await expect(sha256El).toContainText(ARM64_SHA256);

    // 3-Step sideload guide present
    await expect(downloadSection).toContainText(/Install Unknown Apps/i);
    await expect(downloadSection).toContainText(/sha256sum/i);

    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });

  test('falls back gracefully to GitHub Releases when GitHub API returns HTTP 403 with zero undefined text', async ({
    page,
  }) => {
    const appConsoleErrors: string[] = [];
    const pageErrors: string[] = [];
    page.on('console', (msg) => {
      if (msg.type() === 'error') {
        const text = msg.text();
        // Ignore Chromium's built-in resource status log for the mocked 403 API response
        if (!text.includes('status of 403')) {
          appConsoleErrors.push(text);
        }
      }
    });
    page.on('pageerror', (err) => {
      pageErrors.push(err.message);
    });

    await page.route(GITHUB_LATEST_RELEASE_URL, async (route) => {
      await route.fulfill({
        status: 403,
        contentType: 'application/json',
        body: JSON.stringify({ message: 'API rate limit exceeded' }),
      });
    });

    await page.goto('/');

    const downloadSection = page.locator('#download');
    await downloadSection.scrollIntoViewIfNeeded();
    await expect(downloadSection).toBeVisible();

    const apkBtn = page.getByTestId('download-apk-btn');
    await expect(apkBtn).toBeVisible();
    await expect(apkBtn).toHaveAttribute('href', FALLBACK_RELEASE_URL);

    const sectionText = await downloadSection.innerText();
    expect(sectionText).not.toMatch(/\bundefined\b/i);
    expect(sectionText).not.toMatch(/\bNaN\b/);

    expect(appConsoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });

  test('renders all sections at full opacity under prefers-reduced-motion: reduce', async ({
    page,
    viewport,
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await page.emulateMedia({ reducedMotion: 'reduce' });
    await mockLatestRelease(page);
    await page.goto('/');

    const sectionIds = ['#demo', '#stack', '#security', '#download'];
    for (const id of sectionIds) {
      const section = page.locator(id);
      await section.scrollIntoViewIfNeeded();
      await expect(section).toBeVisible();
      const opacity = await section.evaluate((el) => Number(getComputedStyle(el).opacity));
      expect(opacity).toBe(1);
    }

    if ((viewport?.width ?? 1440) >= 1024) {
      for (const chapterId of ['home', 'wallets', 'budgets', 'insights', 'settings']) {
        const card = page.getByTestId(`chapter-card-${chapterId}`);
        const opacity = await card.evaluate((el) => Number(getComputedStyle(el).opacity));
        expect(opacity).toBe(1);
      }
    }

    expect(pageErrors).toEqual([]);
  });

  test('desktop scroll syncs chapters in guided mode and preserves interactive takeover until Resume demo (Review Focus #3)', async ({
    page,
    viewport,
  }) => {
    test.skip(
      (viewport?.width ?? 1440) < 1024,
      'Desktop ScrollTrigger choreography only applies at >= 1024px'
    );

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

    await mockLatestRelease(page);
    await page.goto('/');

    const tablist = page.getByRole('tablist', { name: /cash-io navigation/i });
    await expect(tablist.getByRole('tab', { name: 'Home' })).toHaveAttribute(
      'aria-selected',
      'true'
    );
    await expect(page.getByTestId('guided-cursor')).toBeVisible();

    // (a) Scroll to a lower chapter card ('budgets') while in guided mode -> ScrollTrigger syncs phone tab
    await page.getByTestId('chapter-card-budgets').evaluate((el) => {
      const rect = el.getBoundingClientRect();
      window.scrollTo({ top: window.scrollY + rect.top - 180, behavior: 'instant' });
    });

    await expect(tablist.getByRole('tab', { name: 'Budgets' })).toHaveAttribute(
      'aria-selected',
      'true'
    );
    await expect(page.getByTestId('guided-cursor')).toBeVisible();

    // (b) Click a phone dock tab ('Wallets') to enter interactive mode
    await tablist.getByRole('tab', { name: 'Wallets' }).click();
    await expect(tablist.getByRole('tab', { name: 'Wallets' })).toHaveAttribute(
      'aria-selected',
      'true'
    );
    await expect(page.getByTestId('guided-cursor')).toHaveCount(0);
    await expect(page.getByTestId('resume-demo-btn')).toBeVisible();

    // Scroll across another chapter card ('settings') -> interactive tab must NOT be hijacked
    await page.getByTestId('chapter-card-settings').evaluate((el) => {
      const rect = el.getBoundingClientRect();
      window.scrollTo({ top: window.scrollY + rect.top - 180, behavior: 'instant' });
    });
    await page.evaluate(
      () => new Promise<void>((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve())))
    );

    await expect(tablist.getByRole('tab', { name: 'Wallets' })).toHaveAttribute(
      'aria-selected',
      'true'
    );
    await expect(tablist.getByRole('tab', { name: 'Settings' })).toHaveAttribute(
      'aria-selected',
      'false'
    );
    await expect(page.getByTestId('guided-cursor')).toHaveCount(0);

    // Clicking Resume demo restores guided mode and syncs to the scrolled chapter ('settings')
    await page.getByTestId('resume-demo-btn').click();
    await expect(page.getByTestId('resume-demo-btn')).toHaveCount(0);
    await expect(page.getByTestId('guided-cursor')).toBeVisible();
    await expect(tablist.getByRole('tab', { name: 'Settings' })).toHaveAttribute(
      'aria-selected',
      'true'
    );

    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });
});
