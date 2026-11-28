<script lang="ts">
  import { SAMPLE_LEDGER_DATA, type PostingLeg } from '../../../lib/demo/sampleData';
  import CashIOLogo from '../../brand/CashIOLogo.svelte';

  let expandedTxId = $state<string | null>('tx-grocery-roundup');

  const sparkPoints = $derived.by(() => {
    const data = SAMPLE_LEDGER_DATA.cashflowSparkline;
    const min = Math.min(...data);
    const max = Math.max(...data);
    const range = Math.max(1, max - min);
    const width = 260;
    const height = 56;
    const padX = 6;
    const padY = 8;

    return data.map((value, idx) => {
      const x = padX + (idx / Math.max(1, data.length - 1)) * (width - padX * 2);
      const y = height - padY - ((value - min) / range) * (height - padY * 2);
      return { x: Number(x.toFixed(1)), y: Number(y.toFixed(1)) };
    });
  });

  const polylinePoints = $derived(sparkPoints.map((pt) => `${pt.x},${pt.y}`).join(' '));

  const areaPath = $derived.by(() => {
    if (sparkPoints.length === 0) return '';
    const first = sparkPoints[0];
    const last = sparkPoints[sparkPoints.length - 1];
    const linePart = sparkPoints.map((pt, i) => `${i === 0 ? 'M' : 'L'} ${pt.x} ${pt.y}`).join(' ');
    return `${linePart} L ${last.x} 56 L ${first.x} 56 Z`;
  });

  const lastPoint = $derived(sparkPoints[sparkPoints.length - 1]);

  function formatPostingAmount(leg: PostingLeg): string {
    const sign = leg.amountMinor >= 0 ? '+' : '-';
    const abs = Math.abs(leg.amountMinor);
    if (leg.currency === 'IQD') {
      return `${sign}${abs.toLocaleString('en-US')} IQD`;
    }
    const symbol = leg.currency === 'EUR' ? '€' : '$';
    return `${sign}${symbol}${(abs / 100).toFixed(2)}`;
  }

  function primaryDisplayAmount(postings: readonly PostingLeg[]): { text: string; positive: boolean } {
    const first = postings[0];
    if (!first) return { text: '$0.00', positive: true };
    const isIncomeTx = postings.some((p) => p.category === 'Income');
    if (isIncomeTx) {
      return { text: formatPostingAmount(first), positive: true };
    }
    const totalExpenseMinor = postings
      .filter((p) => p.category === 'Expense')
      .reduce((sum, p) => sum + p.amountMinor, 0);
    const currency = first.currency;
    if (currency === 'IQD') {
      return { text: `-${totalExpenseMinor.toLocaleString('en-US')} IQD`, positive: false };
    }
    const symbol = currency === 'EUR' ? '€' : '$';
    return { text: `-${symbol}${(totalExpenseMinor / 100).toFixed(2)}`, positive: false };
  }
</script>

<div class="flex flex-col gap-3 px-3.5 pt-2 pb-24" data-testid="screen-home">
  <!-- Top Header -->
  <div class="flex items-center justify-between">
    <CashIOLogo size="sm" />
    <span
      class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[10px] font-semibold tracking-wide border"
      style="
        background-color: var(--bg-surface);
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
        color: var(--text-secondary);
      "
    >
      <span class="w-1.5 h-1.5 rounded-full" style="background-color: var(--accent);"></span>
      Air-Gapped · AES-256
    </span>
  </div>

  <!-- Net Worth Card -->
  <section
    class="rounded-[18px] p-3.5 border"
    style="
      background-color: var(--bg-surface);
      border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
    "
  >
    <div class="flex items-center justify-between mb-1">
      <span
        class="text-[10px] font-bold uppercase tracking-[0.14em]"
        style="color: var(--text-secondary);"
      >
        Total Net Worth
      </span>
      <span
        class="text-[10px] font-bold px-2 py-0.5 rounded-full"
        style="
          background-color: var(--accent-soft, rgba(157, 141, 241, 0.16));
          color: var(--accent-light);
        "
      >
        3 Vaults · Σ=0
      </span>
    </div>

    <div
      class="font-display text-[1.75rem] font-extrabold tracking-tight leading-tight mb-3"
      style="color: var(--text-primary);"
    >
      {SAMPLE_LEDGER_DATA.netWorthFormatted}
    </div>

    <!-- Monthly Income / Expense Pills -->
    <div class="grid grid-cols-2 gap-2 mb-3">
      <div
        class="rounded-[12px] px-2.5 py-2 border"
        style="
          background-color: var(--bg-elevated);
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
        "
      >
        <div class="text-[10px] font-semibold" style="color: var(--text-secondary);">
          Monthly Income
        </div>
        <div
          class="font-display text-sm font-bold mt-0.5"
          style="color: var(--status-income);"
        >
          +{SAMPLE_LEDGER_DATA.monthlyIncomeFormatted}
        </div>
      </div>

      <div
        class="rounded-[12px] px-2.5 py-2 border"
        style="
          background-color: var(--bg-elevated);
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
        "
      >
        <div class="text-[10px] font-semibold" style="color: var(--text-secondary);">
          Monthly Expense
        </div>
        <div
          class="font-display text-sm font-bold mt-0.5"
          style="color: var(--status-expense);"
        >
          -{SAMPLE_LEDGER_DATA.monthlyExpenseFormatted}
        </div>
      </div>
    </div>

    <!-- Cashflow Sparkline -->
    <div
      class="rounded-[12px] px-2.5 pt-2 pb-1.5 border"
      style="
        background-color: var(--bg-primary);
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));
      "
    >
      <div class="flex items-center justify-between mb-1">
        <span class="text-[10px] font-semibold" style="color: var(--text-secondary);">
          10-Day Cashflow Velocity
        </span>
        <span class="text-[10px] font-bold" style="color: var(--accent-light);">
          +28.4%
        </span>
      </div>
      <svg
        viewBox="0 0 260 56"
        class="w-full h-12 overflow-visible"
        role="img"
        aria-label="Cashflow sparkline trend"
      >
        <defs>
          <linearGradient id="cashio-spark-fill" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stop-color="var(--accent)" stop-opacity="0.34" />
            <stop offset="100%" stop-color="var(--accent)" stop-opacity="0" />
          </linearGradient>
        </defs>
        <path d={areaPath} fill="url(#cashio-spark-fill)" />
        <polyline
          points={polylinePoints}
          fill="none"
          stroke="var(--accent)"
          stroke-width="2.4"
          stroke-linecap="round"
          stroke-linejoin="round"
        />
        {#if lastPoint}
          <circle cx={lastPoint.x} cy={lastPoint.y} r="4" fill="var(--accent-light)" />
        {/if}
      </svg>
    </div>
  </section>

  <!-- Recent Balanced Postings -->
  <section class="flex flex-col gap-2">
    <div class="flex items-center justify-between px-0.5">
      <h2
        class="font-display text-xs font-bold uppercase tracking-[0.12em]"
        style="color: var(--text-secondary);"
      >
        Recent Balanced Postings
      </h2>
      <span class="text-[10px] font-semibold" style="color: var(--accent-light);">
        Double-Entry
      </span>
    </div>

    {#each SAMPLE_LEDGER_DATA.transactions.slice(0, 4) as tx (tx.id)}
      {@const amount = primaryDisplayAmount(tx.postings)}
      {@const isExpanded = expandedTxId === tx.id}
      <button
        type="button"
        aria-expanded={isExpanded}
        onclick={() => {
          expandedTxId = isExpanded ? null : tx.id;
        }}
        class="w-full text-left rounded-[14px] p-2.5 border transition-colors duration-150 cursor-pointer"
        style="
          background-color: var(--bg-surface);
          border-color: {isExpanded
            ? 'var(--border-highlight, rgba(157, 141, 241, 0.45))'
            : 'var(--border-hairline, rgba(178, 178, 178, 0.14))'};
        "
      >
        <div class="flex items-start justify-between gap-2">
          <div class="min-w-0">
            <div class="flex items-center gap-1.5">
              <span
                class="text-xs font-bold truncate"
                style="color: var(--text-primary);"
              >
                {tx.title}
              </span>
              {#if tx.receiptEncrypted}
                <span
                  title="Encrypted Receipt Attached"
                  class="inline-flex items-center justify-center w-4 h-4 rounded-full shrink-0"
                  style="
                    background-color: var(--accent-soft, rgba(157, 141, 241, 0.16));
                    color: var(--accent-light);
                  "
                >
                  <svg width="10" height="10" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                    <rect
                      x="5"
                      y="11"
                      width="14"
                      height="10"
                      rx="2.5"
                      stroke="currentColor"
                      stroke-width="2.2"
                    />
                    <path
                      d="M8.5 11V7.5C8.5 5.57 10.07 4 12 4C13.93 4 15.5 5.57 15.5 7.5V11"
                      stroke="currentColor"
                      stroke-width="2.2"
                      stroke-linecap="round"
                    />
                  </svg>
                </span>
              {/if}
            </div>
            <div class="text-[10px] mt-0.5" style="color: var(--text-secondary);">
              {tx.subtitle} · {tx.timestamp}
            </div>
          </div>

          <div class="flex flex-col items-end shrink-0 gap-1">
            <span
              class="font-display text-xs font-bold"
              style="color: {amount.positive ? 'var(--status-income)' : 'var(--status-expense)'};"
            >
              {amount.text}
            </span>
            <span
              class="text-[9px] font-bold px-1.5 py-0.5 rounded-md"
              style="
                background-color: var(--bg-elevated);
                color: var(--accent-light);
              "
            >
              Σ=0
            </span>
          </div>
        </div>

        {#if isExpanded}
          <div
            class="mt-2 pt-2 border-t flex flex-col gap-1"
            style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));"
          >
            {#each tx.postings as leg (leg.account + leg.amountMinor)}
              <div class="flex items-center justify-between text-[10px]">
                <span class="truncate" style="color: var(--text-secondary);">
                  {leg.account}
                </span>
                <span
                  class="font-mono font-semibold shrink-0 ml-2"
                  style="color: {leg.amountMinor >= 0 ? 'var(--status-income)' : 'var(--text-primary)'};"
                >
                  {formatPostingAmount(leg)}
                </span>
              </div>
            {/each}
          </div>
        {/if}
      </button>
    {/each}
  </section>
</div>
