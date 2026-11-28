import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  DOCK_TABS,
  DEMO_CHAPTERS,
  createDemoController,
  type DemoSnapshot,
  type PhoneTabId,
} from '../../src/lib/demo/demoScript';
import { SAMPLE_LEDGER_DATA } from '../../src/lib/demo/sampleData';

describe('DOCK_TABS and DEMO_CHAPTERS configuration', () => {
  it('orders DOCK_TABS in exact Cash-IO MainScaffold order with valid coordinates', () => {
    assert.deepEqual(
      DOCK_TABS.map((tab) => tab.id),
      ['wallets', 'budgets', 'home', 'insights', 'settings']
    );
    assert.deepEqual(
      DOCK_TABS.map((tab) => tab.label),
      ['Wallets', 'Budgets', 'Home', 'Insights', 'Settings']
    );

    for (const tab of DOCK_TABS) {
      assert.ok(tab.dockX >= 0 && tab.dockX <= 100, `${tab.id} dockX out of 0..100`);
      assert.ok(tab.dockY >= 0 && tab.dockY <= 100, `${tab.id} dockY out of 0..100`);
    }
  });

  it('defines 5 unique DEMO_CHAPTERS covering all tabs with >= 2 bounded cursor steps each', () => {
    assert.equal(DEMO_CHAPTERS.length, 5);
    assert.deepEqual(
      DEMO_CHAPTERS.map((chapter) => chapter.id),
      ['home', 'wallets', 'budgets', 'insights', 'settings']
    );

    const uniqueIds = new Set<PhoneTabId>(DEMO_CHAPTERS.map((c) => c.id));
    assert.equal(uniqueIds.size, 5);

    for (const chapter of DEMO_CHAPTERS) {
      assert.ok(chapter.badge.length > 0);
      assert.ok(chapter.title.length > 0);
      assert.ok(chapter.subtitle.length > 0);
      assert.ok(chapter.description.length > 0);
      assert.ok(chapter.highlights.length > 0);
      assert.ok(
        chapter.cursorPath.length >= 2,
        `Chapter "${chapter.id}" must have at least 2 cursor steps`
      );
      assert.ok(
        chapter.cursorPath.some((step) => step.action === 'tap'),
        `Chapter "${chapter.id}" must include at least one tap step`
      );

      for (const step of chapter.cursorPath) {
        assert.ok(step.x >= 0 && step.x <= 100, `${chapter.id} step.x out of 0..100`);
        assert.ok(step.y >= 0 && step.y <= 100, `${chapter.id} step.y out of 0..100`);
        assert.ok(step.delayMs >= 0, `${chapter.id} step.delayMs must be non-negative`);
      }
    }
  });
});

describe('createDemoController state machine', () => {
  it('starts in guided mode on home tab with visible cursor and respects reducedMotion=false by default', () => {
    const controller = createDemoController();
    const snap = controller.getSnapshot();

    assert.equal(snap.mode, 'guided');
    assert.equal(snap.activeTab, 'home');
    assert.equal(snap.activeChapterId, 'home');
    assert.equal(snap.cursor.visible, true);
    assert.equal(snap.cursor.instant, false);
    assert.equal(snap.cursor.tapping, false);

    const homeChapter = DEMO_CHAPTERS.find((c) => c.id === 'home');
    assert.ok(homeChapter);
    assert.equal(snap.cursor.x, homeChapter.cursorPath[0].x);
    assert.equal(snap.cursor.y, homeChapter.cursorPath[0].y);
  });

  it('switches activeTab and moves cursor to chapter start on setChapter while in guided mode', () => {
    const controller = createDemoController();
    const received: DemoSnapshot[] = [];
    const unsubscribe = controller.subscribe((snap) => received.push(snap));

    controller.setChapter('wallets');
    const snap = controller.getSnapshot();

    assert.equal(snap.mode, 'guided');
    assert.equal(snap.activeChapterId, 'wallets');
    assert.equal(snap.activeTab, 'wallets');
    assert.equal(snap.cursor.visible, true);

    const walletsChapter = DEMO_CHAPTERS.find((c) => c.id === 'wallets');
    assert.ok(walletsChapter);
    assert.equal(snap.cursor.x, walletsChapter.cursorPath[0].x);
    assert.equal(snap.cursor.y, walletsChapter.cursorPath[0].y);
    assert.equal(received.length, 1);

    unsubscribe();
    controller.setChapter('budgets');
    assert.equal(received.length, 1);
  });

  it('switches to interactive mode, hides cursor, and selects tab on onUserInteract', () => {
    const controller = createDemoController();
    controller.onUserInteract('budgets');

    const snap = controller.getSnapshot();
    assert.equal(snap.mode, 'interactive');
    assert.equal(snap.activeTab, 'budgets');
    assert.equal(snap.cursor.visible, false);
    assert.equal(snap.cursor.tapping, false);
  });

  it('Review Focus #3: setChapter updates activeChapterId without overriding activeTab or re-showing cursor in interactive mode, and resumeGuided syncs them', () => {
    const controller = createDemoController();
    controller.onUserInteract('budgets');

    controller.setChapter('insights');
    const duringInteractive = controller.getSnapshot();
    assert.equal(duringInteractive.mode, 'interactive');
    assert.equal(duringInteractive.activeChapterId, 'insights');
    assert.equal(duringInteractive.activeTab, 'budgets');
    assert.equal(duringInteractive.cursor.visible, false);
    assert.equal(duringInteractive.cursor.tapping, false);

    // Guided cursor ticks during interactive mode must not re-show cursor or change tab
    controller.advanceCursorStep(1);
    const afterTick = controller.getSnapshot();
    assert.equal(afterTick.activeTab, 'budgets');
    assert.equal(afterTick.cursor.visible, false);

    controller.resumeGuided();
    const resumed = controller.getSnapshot();
    const insightsChapter = DEMO_CHAPTERS.find((c) => c.id === 'insights');
    assert.ok(insightsChapter);
    assert.equal(resumed.mode, 'guided');
    assert.equal(resumed.activeChapterId, 'insights');
    assert.equal(resumed.activeTab, 'insights');
    assert.equal(resumed.cursor.visible, true);
    assert.equal(resumed.cursor.x, insightsChapter.cursorPath[0].x);
    assert.equal(resumed.cursor.y, insightsChapter.cursorPath[0].y);
  });

  it('Review Focus #4: reducedMotion=true sets cursor.instant=true and never sets cursor.tapping=true on tap steps', () => {
    const controller = createDemoController({ reducedMotion: true, initialTab: 'wallets' });
    assert.equal(controller.getSnapshot().cursor.instant, true);

    const walletsChapter = DEMO_CHAPTERS.find((c) => c.id === 'wallets');
    assert.ok(walletsChapter);
    const tapIndex = walletsChapter.cursorPath.findIndex((step) => step.action === 'tap');
    assert.ok(tapIndex >= 0);

    controller.advanceCursorStep(tapIndex);
    const snap = controller.getSnapshot();
    assert.equal(snap.cursor.instant, true);
    assert.equal(snap.cursor.tapping, false);
    assert.equal(snap.cursor.x, walletsChapter.cursorPath[tapIndex].x);
    assert.equal(snap.cursor.y, walletsChapter.cursorPath[tapIndex].y);

    // Toggling reduced motion off allows tapping on tap steps, and back on clears tapping
    controller.setReducedMotion(false);
    controller.advanceCursorStep(tapIndex);
    assert.equal(controller.getSnapshot().cursor.instant, false);
    assert.equal(controller.getSnapshot().cursor.tapping, true);

    controller.setReducedMotion(true);
    assert.equal(controller.getSnapshot().cursor.instant, true);
    assert.equal(controller.getSnapshot().cursor.tapping, false);
  });
});

describe('SAMPLE_LEDGER_DATA double-entry zero-sum invariants', () => {
  it('enforces >= 2 postings, integer minor units, and strict zero-sum per transaction', () => {
    assert.ok(SAMPLE_LEDGER_DATA.transactions.length >= 3);

    for (const tx of SAMPLE_LEDGER_DATA.transactions) {
      assert.ok(
        tx.postings.length >= 2,
        `Transaction "${tx.id}" must have at least 2 postings`
      );

      const sumsByCurrency = new Map<string, number>();
      let totalSum = 0;

      for (const leg of tx.postings) {
        assert.ok(
          Number.isInteger(leg.amountMinor),
          `Posting in "${tx.id}" must use integer minor units, got ${leg.amountMinor}`
        );
        totalSum += leg.amountMinor;
        sumsByCurrency.set(
          leg.currency,
          (sumsByCurrency.get(leg.currency) ?? 0) + leg.amountMinor
        );
      }

      assert.equal(
        totalSum,
        0,
        `Transaction "${tx.id}" total postings sum must equal 0, got ${totalSum}`
      );
      for (const [currency, sum] of sumsByCurrency.entries()) {
        assert.equal(
          sum,
          0,
          `Transaction "${tx.id}" (${currency}) postings sum must equal 0, got ${sum}`
        );
      }
    }
  });

  it('includes USD, EUR, and IQD wallets along with budgets, goals, insights, and vaults', () => {
    const currencies = new Set(SAMPLE_LEDGER_DATA.wallets.map((w) => w.currency));
    assert.ok(currencies.has('USD'), 'Expected USD wallet');
    assert.ok(currencies.has('EUR'), 'Expected EUR wallet');
    assert.ok(currencies.has('IQD'), 'Expected IQD wallet');

    assert.ok(SAMPLE_LEDGER_DATA.cashflowSparkline.length >= 6);
    assert.ok(SAMPLE_LEDGER_DATA.budgets.length >= 3);
    assert.ok(SAMPLE_LEDGER_DATA.goals.length >= 2);
    assert.ok(SAMPLE_LEDGER_DATA.insights.length >= 2);
    assert.ok(SAMPLE_LEDGER_DATA.vaults.length >= 2);
  });
});
