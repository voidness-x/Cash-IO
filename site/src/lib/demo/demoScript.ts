export type PhoneTabId = 'wallets' | 'budgets' | 'home' | 'insights' | 'settings';

export interface DockTabSpec {
  id: PhoneTabId;
  label: string;
  dockX: number;
  dockY: number;
}

export const DOCK_TABS: readonly DockTabSpec[] = [
  { id: 'wallets', label: 'Wallets', dockX: 14, dockY: 92 },
  { id: 'budgets', label: 'Budgets', dockX: 32, dockY: 92 },
  { id: 'home', label: 'Home', dockX: 50, dockY: 92 },
  { id: 'insights', label: 'Insights', dockX: 68, dockY: 92 },
  { id: 'settings', label: 'Settings', dockX: 86, dockY: 92 },
];

export interface CursorStep {
  x: number;
  y: number;
  action: 'move' | 'tap';
  target?: string;
  delayMs: number;
  tab?: PhoneTabId;
}

export interface DemoChapter {
  id: PhoneTabId;
  badge: string;
  title: string;
  subtitle: string;
  description: string;
  highlights: readonly string[];
  cursorPath: readonly CursorStep[];
}

export const DEMO_CHAPTERS: readonly DemoChapter[] = [
  {
    id: 'home',
    badge: '01 · Double-Entry Core',
    title: 'Zero-Sum Ledger Home',
    subtitle: 'Every movement balances to zero.',
    description:
      'Cash-IO records split postings across assets, liabilities, income, and expenses so net worth and cashflow never drift.',
    highlights: [
      'Real-time net worth across encrypted vaults',
      'Split postings with automatic round-up legs',
      '7-day cashflow sparkline at a glance',
    ],
    cursorPath: [
      { x: 50, y: 24, action: 'move', target: 'net-worth-card', delayMs: 650, tab: 'home' },
      { x: 48, y: 58, action: 'tap', target: 'tx-grocery-roundup', delayMs: 900, tab: 'home' },
      { x: 50, y: 74, action: 'move', target: 'sparkline', delayMs: 800, tab: 'home' },
    ],
  },
  {
    id: 'wallets',
    badge: '02 · Multi-Currency',
    title: 'Wallets & Isolated Vaults',
    subtitle: 'USD, EUR, and IQD in one local ledger.',
    description:
      'Separate Personal, Business, and Emergency vaults with native currency precision and asset/liability tracking.',
    highlights: [
      'Native minor-unit integer math per currency',
      'Personal, Business, and Emergency vault separation',
      'Asset and Liability cards unified under one roof',
    ],
    cursorPath: [
      { x: 14, y: 92, action: 'move', target: 'dock-wallets', delayMs: 550, tab: 'wallets' },
      { x: 14, y: 92, action: 'tap', target: 'dock-wallets', delayMs: 450, tab: 'wallets' },
      { x: 52, y: 42, action: 'tap', target: 'wallet-eur-travel', delayMs: 900, tab: 'wallets' },
      { x: 52, y: 62, action: 'move', target: 'wallet-iqd-cash', delayMs: 800, tab: 'wallets' },
    ],
  },
  {
    id: 'budgets',
    badge: '03 · 50 / 30 / 20 & Goals',
    title: 'Envelopes & Locked Goals',
    subtitle: 'Needs, Wants, and Savings on autopilot.',
    description:
      'Track 50/30/20 bucket pacing alongside locked savings vaults fueled by spare-change round-ups.',
    highlights: [
      'Live Needs / Wants / Savings progress meters',
      'Locked goal vaults prevent accidental spending',
      'Automatic round-up posting leg on everyday purchases',
    ],
    cursorPath: [
      { x: 32, y: 92, action: 'move', target: 'dock-budgets', delayMs: 550, tab: 'budgets' },
      { x: 32, y: 92, action: 'tap', target: 'dock-budgets', delayMs: 450, tab: 'budgets' },
      { x: 50, y: 38, action: 'tap', target: 'budget-needs', delayMs: 850, tab: 'budgets' },
      { x: 54, y: 70, action: 'tap', target: 'goal-runway', delayMs: 900, tab: 'budgets' },
    ],
  },
  {
    id: 'insights',
    badge: '04 · Local Telemetry',
    title: 'Actionable Cashflow Insights',
    subtitle: 'Computed on-device, zero cloud scraping.',
    description:
      'Surface savings velocity, bucket pacing warnings, and encrypted receipt verification without leaving your phone.',
    highlights: [
      'Savings velocity & burn-rate deltas',
      'Zero external analytics or bank-credential harvesting',
      'Encrypted receipt attachment audit trail',
    ],
    cursorPath: [
      { x: 68, y: 92, action: 'move', target: 'dock-insights', delayMs: 550, tab: 'insights' },
      { x: 68, y: 92, action: 'tap', target: 'dock-insights', delayMs: 450, tab: 'insights' },
      { x: 50, y: 36, action: 'tap', target: 'insight-velocity', delayMs: 900, tab: 'insights' },
      { x: 50, y: 60, action: 'move', target: 'insight-pacing', delayMs: 800, tab: 'insights' },
    ],
  },
  {
    id: 'settings',
    badge: '05 · Sovereignty & Security',
    title: 'Vault Keys & Theme Studio',
    subtitle: 'SQLCipher encryption + 8 theme presets.',
    description:
      'Own your financial database with local SQLCipher encryption, offline backups, and instant theme customization.',
    highlights: [
      'AES-256 SQLCipher database locked on device',
      'Zero-knowledge local JSON/SQLite export',
      '8 built-in dark & light palette presets',
    ],
    cursorPath: [
      { x: 86, y: 92, action: 'move', target: 'dock-settings', delayMs: 550, tab: 'settings' },
      { x: 86, y: 92, action: 'tap', target: 'dock-settings', delayMs: 450, tab: 'settings' },
      { x: 50, y: 40, action: 'tap', target: 'vault-sqlcipher', delayMs: 850, tab: 'settings' },
      { x: 50, y: 66, action: 'move', target: 'theme-preview-row', delayMs: 800, tab: 'settings' },
    ],
  },
];

export interface DemoSnapshot {
  mode: 'guided' | 'interactive';
  activeTab: PhoneTabId;
  activeChapterId: PhoneTabId;
  cursor: {
    x: number;
    y: number;
    tapping: boolean;
    visible: boolean;
    instant: boolean;
  };
}

export interface DemoController {
  getSnapshot(): DemoSnapshot;
  setChapter(tab: PhoneTabId): void;
  advanceCursorStep(stepIndex: number): void;
  onUserInteract(tab?: PhoneTabId): void;
  resumeGuided(): void;
  setReducedMotion(reduced: boolean): void;
  subscribe(listener: (snap: DemoSnapshot) => void): () => void;
}

function getChapter(tab: PhoneTabId): DemoChapter {
  return DEMO_CHAPTERS.find((chapter) => chapter.id === tab) ?? DEMO_CHAPTERS[0];
}

function getFirstStep(tab: PhoneTabId): CursorStep {
  return getChapter(tab).cursorPath[0] ?? { x: 50, y: 50, action: 'move', delayMs: 0 };
}

/** Creates the state machine coordinating scroll-guided cursor tours and direct user taps. */
export function createDemoController(options?: {
  reducedMotion?: boolean;
  initialTab?: PhoneTabId;
}): DemoController {
  const initialTab: PhoneTabId = options?.initialTab ?? 'home';
  const initialStep = getFirstStep(initialTab);
  let reducedMotion = Boolean(options?.reducedMotion);

  const state: DemoSnapshot = {
    mode: 'guided',
    activeTab: initialTab,
    activeChapterId: initialTab,
    cursor: {
      x: initialStep.x,
      y: initialStep.y,
      tapping: false,
      visible: true,
      instant: reducedMotion,
    },
  };

  const listeners = new Set<(snap: DemoSnapshot) => void>();

  function cloneSnapshot(): DemoSnapshot {
    return {
      mode: state.mode,
      activeTab: state.activeTab,
      activeChapterId: state.activeChapterId,
      cursor: { ...state.cursor },
    };
  }

  function notify(): void {
    const snap = cloneSnapshot();
    for (const listener of listeners) {
      listener(snap);
    }
  }

  function applyStep(step: CursorStep): void {
    state.cursor.x = step.x;
    state.cursor.y = step.y;
    state.cursor.tapping = !reducedMotion && step.action === 'tap';
    if (step.tab !== undefined) {
      state.activeTab = step.tab;
    }
  }

  return {
    getSnapshot(): DemoSnapshot {
      return cloneSnapshot();
    },

    setChapter(tab: PhoneTabId): void {
      state.activeChapterId = tab;
      if (state.mode === 'guided') {
        state.activeTab = tab;
        applyStep(getFirstStep(tab));
      }
      notify();
    },

    advanceCursorStep(stepIndex: number): void {
      if (state.mode !== 'guided') return;
      if (!Number.isInteger(stepIndex) || stepIndex < 0) return;

      const chapter = getChapter(state.activeChapterId);
      if (chapter.cursorPath.length === 0) return;

      const step = chapter.cursorPath[stepIndex % chapter.cursorPath.length];
      applyStep(step);
      notify();
    },

    onUserInteract(tab?: PhoneTabId): void {
      state.mode = 'interactive';
      state.cursor.visible = false;
      state.cursor.tapping = false;
      if (tab !== undefined) {
        state.activeTab = tab;
      }
      notify();
    },

    resumeGuided(): void {
      state.mode = 'guided';
      state.activeTab = state.activeChapterId;
      state.cursor.visible = true;
      applyStep(getFirstStep(state.activeChapterId));
      notify();
    },

    setReducedMotion(reduced: boolean): void {
      reducedMotion = Boolean(reduced);
      state.cursor.instant = reducedMotion;
      if (reducedMotion) {
        state.cursor.tapping = false;
      }
      notify();
    },

    subscribe(listener: (snap: DemoSnapshot) => void): () => void {
      listeners.add(listener);
      return () => {
        listeners.delete(listener);
      };
    },
  };
}
