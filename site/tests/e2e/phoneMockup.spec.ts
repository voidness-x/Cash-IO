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
});
