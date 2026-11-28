import { expect, test } from '@playwright/test';

test.describe('Cash-IO Interactive Phone Mockup', () => {
  test('renders 5-tab floating pill dock with Home active and guided cursor visible', async ({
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

    const tablist = page.getByRole('tablist', { name: /cash-io navigation/i });
    await expect(tablist).toBeVisible();

    const expectedTabs = ['Wallets', 'Budgets', 'Home', 'Insights', 'Settings'];
    for (const label of expectedTabs) {
      await expect(tablist.getByRole('tab', { name: label })).toBeVisible();
    }

    await expect(tablist.getByRole('tab', { name: 'Home' })).toHaveAttribute(
      'aria-selected',
      'true'
    );
    await expect(page.getByTestId('guided-cursor')).toBeVisible();
    await expect(page.getByTestId('resume-demo-btn')).toHaveCount(0);

    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });

  test('clicking Wallets tab pauses guided cursor, shows Resume demo, and displays USD/EUR/IQD wallets', async ({
    page,
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await page.goto('/');

    const tablist = page.getByRole('tablist', { name: /cash-io navigation/i });
    await tablist.getByRole('tab', { name: 'Wallets' }).click();

    await expect(tablist.getByRole('tab', { name: 'Wallets' })).toHaveAttribute(
      'aria-selected',
      'true'
    );
    await expect(page.getByTestId('guided-cursor')).toHaveCount(0);
    await expect(page.getByTestId('resume-demo-btn')).toBeVisible();

    const phone = page.getByTestId('phone-mockup');
    await expect(phone).toContainText('USD');
    await expect(phone).toContainText('EUR');
    await expect(phone).toContainText('IQD');
    expect(pageErrors).toEqual([]);
  });

  test('clicking Budgets tab lets user toggle goal-lock-toggle and updates aria-checked', async ({
    page,
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await page.goto('/');

    const tablist = page.getByRole('tablist', { name: /cash-io navigation/i });
    await tablist.getByRole('tab', { name: 'Budgets' }).click();

    const lockToggle = page.getByTestId('goal-lock-toggle');
    await expect(lockToggle).toBeVisible();

    const initialState = await lockToggle.getAttribute('aria-checked');
    expect(initialState).toBe('true');

    await lockToggle.click();
    await expect(lockToggle).toHaveAttribute('aria-checked', 'false');

    await lockToggle.click();
    await expect(lockToggle).toHaveAttribute('aria-checked', 'true');
    expect(pageErrors).toEqual([]);
  });

  test('clicking Resume demo restores guided mode and hides Resume demo button', async ({
    page,
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await page.goto('/');

    const tablist = page.getByRole('tablist', { name: /cash-io navigation/i });
    await tablist.getByRole('tab', { name: 'Wallets' }).click();

    const resumeBtn = page.getByTestId('resume-demo-btn');
    await expect(resumeBtn).toBeVisible();
    await expect(page.getByTestId('guided-cursor')).toHaveCount(0);

    await resumeBtn.click();

    await expect(resumeBtn).toHaveCount(0);
    await expect(page.getByTestId('guided-cursor')).toBeVisible();
    await expect(tablist.getByRole('tab', { name: 'Home' })).toHaveAttribute(
      'aria-selected',
      'true'
    );
    expect(pageErrors).toEqual([]);
  });

  test('guided cursor autoplay advances through multiple steps beyond step 1', async ({
    page,
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await page.goto('/');

    const cursor = page.getByTestId('guided-cursor');
    await expect(cursor).toBeVisible();

    // Home chapter path: step 0 (y=24) -> step 1 (y=58, 650ms) -> step 2 (y=74, +900ms)
    // Verify cursor first advances past step 0 into step 1 (>= 45%), then advances past step 1 into step 2 (>= 68%)
    await expect
      .poll(
        async () =>
          cursor.evaluate((el) => Number.parseFloat((el as HTMLElement).style.top || '0')),
        { timeout: 3000 }
      )
      .toBeGreaterThanOrEqual(45);

    await expect
      .poll(
        async () =>
          cursor.evaluate((el) => Number.parseFloat((el as HTMLElement).style.top || '0')),
        { timeout: 4000 }
      )
      .toBeGreaterThanOrEqual(68);

    expect(pageErrors).toEqual([]);
  });
});
