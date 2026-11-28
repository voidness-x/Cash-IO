export type CurrencyCode = 'USD' | 'EUR' | 'IQD';

export interface PostingLeg {
  account: string;
  category: 'Asset' | 'Liability' | 'Income' | 'Expense';
  /** Integer minor units; positive = debit/inflow, negative = credit/outflow. */
  amountMinor: number;
  currency: CurrencyCode;
}

export interface SampleTransaction {
  id: string;
  title: string;
  subtitle: string;
  timestamp: string;
  postings: readonly PostingLeg[];
  receiptEncrypted?: boolean;
}

export interface SampleWallet {
  id: string;
  name: string;
  currency: CurrencyCode;
  balanceFormatted: string;
  type: 'Asset' | 'Liability';
  vault: 'Personal' | 'Business' | 'Emergency';
}

export interface SampleBudget {
  id: string;
  name: string;
  bucket: 'Needs' | 'Wants' | 'Savings';
  spent: number;
  limit: number;
  currency: CurrencyCode;
}

export interface SampleGoalVault {
  id: string;
  name: string;
  saved: number;
  target: number;
  locked: boolean;
  roundUpEnabled: boolean;
}

export interface SampleInsight {
  id: string;
  title: string;
  detail: string;
  metric: string;
  severity: 'positive' | 'warning' | 'neutral';
}

export interface SampleVaultSummary {
  id: string;
  name: string;
  type: string;
  badge: string;
}

export interface SampleLedgerData {
  netWorthFormatted: string;
  monthlyIncomeFormatted: string;
  monthlyExpenseFormatted: string;
  cashflowSparkline: readonly number[];
  transactions: readonly SampleTransaction[];
  wallets: readonly SampleWallet[];
  budgets: readonly SampleBudget[];
  goals: readonly SampleGoalVault[];
  insights: readonly SampleInsight[];
  vaults: readonly SampleVaultSummary[];
}

export const SAMPLE_LEDGER_DATA: SampleLedgerData = {
  netWorthFormatted: '$17,678.40',
  monthlyIncomeFormatted: '$4,800.00',
  monthlyExpenseFormatted: '$1,847.00',
  cashflowSparkline: [32, 41, 38, 52, 49, 64, 61, 74, 79, 86],
  transactions: [
    {
      id: 'tx-payroll',
      title: 'Consulting Retainer',
      subtitle: 'Income -> USD Checking',
      timestamp: 'Today, 09:15',
      postings: [
        { account: 'Asset:USD Checking', category: 'Asset', amountMinor: 480000, currency: 'USD' },
        { account: 'Income:Consulting', category: 'Income', amountMinor: -480000, currency: 'USD' },
      ],
    },
    {
      id: 'tx-grocery-roundup',
      title: 'Fresh Market + Round-Up',
      subtitle: 'Split posting across 3 legs',
      timestamp: 'Yesterday, 18:40',
      receiptEncrypted: true,
      postings: [
        { account: 'Expense:Groceries', category: 'Expense', amountMinor: 8000, currency: 'USD' },
        { account: 'Asset:Round-Up Vault', category: 'Asset', amountMinor: 450, currency: 'USD' },
        { account: 'Asset:USD Checking', category: 'Asset', amountMinor: -8450, currency: 'USD' },
      ],
    },
    {
      id: 'tx-espresso-eur',
      title: 'Studio Espresso & Transit',
      subtitle: 'Euro Travel Card',
      timestamp: 'Nov 26, 11:20',
      postings: [
        { account: 'Expense:Dining & Coffee', category: 'Expense', amountMinor: 1840, currency: 'EUR' },
        { account: 'Asset:Euro Travel Card', category: 'Asset', amountMinor: -1840, currency: 'EUR' },
      ],
    },
    {
      id: 'tx-fiber-iqd',
      title: 'Fiber Internet & Power',
      subtitle: 'Baghdad Cash Vault',
      timestamp: 'Nov 24, 14:05',
      postings: [
        { account: 'Expense:Utilities', category: 'Expense', amountMinor: 65000, currency: 'IQD' },
        { account: 'Asset:Baghdad Cash Vault', category: 'Asset', amountMinor: -65000, currency: 'IQD' },
      ],
    },
    {
      id: 'tx-cloud-liab',
      title: 'Cloud Compute Renewal',
      subtitle: 'Business Platinum · Encrypted Receipt',
      timestamp: 'Nov 22, 08:00',
      receiptEncrypted: true,
      postings: [
        { account: 'Expense:Infrastructure', category: 'Expense', amountMinor: 4200, currency: 'USD' },
        { account: 'Liability:Business Platinum', category: 'Liability', amountMinor: -4200, currency: 'USD' },
      ],
    },
  ],
  wallets: [
    {
      id: 'w-usd-checking',
      name: 'USD Checking',
      currency: 'USD',
      balanceFormatted: '$14,280.50',
      type: 'Asset',
      vault: 'Personal',
    },
    {
      id: 'w-eur-travel',
      name: 'Euro Travel Card',
      currency: 'EUR',
      balanceFormatted: '€2,415.60',
      type: 'Asset',
      vault: 'Personal',
    },
    {
      id: 'w-iqd-cash',
      name: 'Baghdad Cash Vault',
      currency: 'IQD',
      balanceFormatted: '1,850,000 IQD',
      type: 'Asset',
      vault: 'Emergency',
    },
    {
      id: 'w-biz-card',
      name: 'Business Platinum',
      currency: 'USD',
      balanceFormatted: '-$640.00',
      type: 'Liability',
      vault: 'Business',
    },
  ],
  budgets: [
    {
      id: 'b-needs',
      name: 'Housing & Utilities',
      bucket: 'Needs',
      spent: 1420,
      limit: 1800,
      currency: 'USD',
    },
    {
      id: 'b-wants',
      name: 'Dining & Travel',
      bucket: 'Wants',
      spent: 385,
      limit: 550,
      currency: 'USD',
    },
    {
      id: 'b-savings',
      name: 'Emergency Reserve',
      bucket: 'Savings',
      spent: 1200,
      limit: 1500,
      currency: 'USD',
    },
  ],
  goals: [
    {
      id: 'g-runway',
      name: '6-Month Runway',
      saved: 12400,
      target: 18000,
      locked: true,
      roundUpEnabled: true,
    },
    {
      id: 'g-workstation',
      name: 'Workstation Upgrade',
      saved: 1850,
      target: 2500,
      locked: false,
      roundUpEnabled: true,
    },
  ],
  insights: [
    {
      id: 'i-velocity',
      title: 'Savings Velocity Up',
      detail: 'Zero-sum transfers kept 28% of net inflow inside locked vaults.',
      metric: '+28.4%',
      severity: 'positive',
    },
    {
      id: 'i-pacing',
      title: 'Wants Bucket Pacing',
      detail: 'Dining & Travel stands at 70% with 9 days left in the monthly cycle.',
      metric: '70% used',
      severity: 'neutral',
    },
    {
      id: 'i-receipt',
      title: 'Encrypted Receipt Attached',
      detail: 'Cloud Compute Renewal verified with local SQLCipher vault key.',
      metric: '$42.00',
      severity: 'warning',
    },
  ],
  vaults: [
    { id: 'v-personal', name: 'Personal Ledger', type: 'Primary', badge: 'SQLCipher' },
    { id: 'v-business', name: 'Studio Ops', type: 'Business', badge: 'Multi-Currency' },
    { id: 'v-emergency', name: 'Cold Reserve', type: 'Emergency', badge: 'Locked' },
  ],
};
