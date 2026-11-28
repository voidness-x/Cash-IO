<script lang="ts">
  import { SAMPLE_LEDGER_DATA } from '../../../lib/demo/sampleData';

  type RangeKey = '30D' | '90D' | 'YTD';
  const ranges: readonly RangeKey[] = ['30D', '90D', 'YTD'];

  let selectedRange = $state<RangeKey>('30D');

  const runwayByRange: Record<RangeKey, { months: string; tier: string; pct: number }> = {
    '30D': { months: '6.7 mo', tier: 'Strong Tier', pct: 84 },
    '90D': { months: '6.4 mo', tier: 'Strong Tier', pct: 80 },
    YTD: { months: '7.1 mo', tier: 'Fortress Tier', pct: 90 },
  };

  const activeRunway = $derived(runwayByRange[selectedRange]);
</script>

<div class="flex flex-col gap-3 px-3.5 pt-2 pb-24" data-testid="screen-insights">
  <!-- Header -->
  <div class="flex items-center justify-between gap-2">
    <div>
      <h2 class="font-display text-lg font-extrabold" style="color: var(--text-primary);">
        Insights
      </h2>
      <p class="text-[11px]" style="color: var(--text-secondary);">
        Local Rust engine analytics
      </p>
    </div>

    <div
      class="inline-flex items-center gap-1 p-0.5 rounded-full border"
      style="
        background-color: var(--bg-surface);
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
      "
      role="group"
      aria-label="Insights timeframe"
    >
      {#each ranges as range (range)}
        {@const active = selectedRange === range}
        <button
          type="button"
          aria-pressed={active}
          onclick={() => {
            selectedRange = range;
          }}
          class="px-2 py-0.5 rounded-full text-[10px] font-bold cursor-pointer transition-colors"
          style="
            background-color: {active ? 'var(--accent)' : 'transparent'};
            color: {active ? 'var(--on-accent, #0B0F17)' : 'var(--text-secondary)'};
          "
        >
          {range}
        </button>
      {/each}
    </div>
  </div>

  <!-- Zero-Telemetry On-Device Badge -->
  <div
    class="rounded-[14px] px-3 py-2 border flex items-center justify-between gap-2"
    style="
      background-color: var(--accent-soft, rgba(157, 141, 241, 0.14));
      border-color: var(--border-highlight, rgba(157, 141, 241, 0.35));
    "
  >
    <div class="flex items-center gap-2 min-w-0">
      <svg
        width="16"
        height="16"
        viewBox="0 0 24 24"
        fill="none"
        aria-hidden="true"
        class="shrink-0"
        style="color: var(--accent-light);"
      >
        <rect x="6" y="6" width="12" height="12" rx="2.5" stroke="currentColor" stroke-width="1.9" />
        <path
          d="M9 2.5V6M15 2.5V6M9 18V21.5M15 18V21.5M2.5 9H6M2.5 15H6M18 9H21.5M18 15H21.5"
          stroke="currentColor"
          stroke-width="1.8"
          stroke-linecap="round"
        />
      </svg>
      <span class="text-[11px] font-bold truncate" style="color: var(--text-primary);">
        Zero-Telemetry · On-Device
      </span>
    </div>
    <span class="text-[10px] font-bold shrink-0" style="color: var(--accent-light);">
      0 KB Sent
    </span>
  </div>

  <!-- Runway Adequacy Tier -->
  <section
    class="rounded-[16px] p-3 border"
    style="
      background-color: var(--bg-surface);
      border-color: var(--border-hairline, rgba(178, 178, 178, 0.16));
    "
  >
    <div class="flex items-center justify-between mb-1">
      <span
        class="text-[10px] font-bold uppercase tracking-[0.12em]"
        style="color: var(--text-secondary);"
      >
        Runway Adequacy Tier
      </span>
      <span
        class="text-[10px] font-bold px-2 py-0.5 rounded-full"
        style="
          background-color: var(--accent-soft, rgba(157, 141, 241, 0.16));
          color: var(--accent-light);
        "
      >
        {activeRunway.tier}
      </span>
    </div>

    <div class="flex items-baseline justify-between mb-2">
      <span class="font-display text-2xl font-extrabold" style="color: var(--text-primary);">
        {activeRunway.months}
      </span>
      <span class="text-[11px]" style="color: var(--text-secondary);">
        Liquid reserve coverage
      </span>
    </div>

    <div class="w-full h-2 rounded-full overflow-hidden" style="background-color: var(--bg-elevated);">
      <div
        class="h-full rounded-full transition-all duration-300"
        style="width: {activeRunway.pct}%; background-color: var(--status-income);"
      ></div>
    </div>
  </section>

  <!-- Velocity Spike & Intelligence Cards -->
  <div class="flex flex-col gap-2">
    {#each SAMPLE_LEDGER_DATA.insights as card (card.id)}
      {@const badgeColor =
        card.severity === 'positive'
          ? 'var(--status-income)'
          : card.severity === 'warning'
            ? 'var(--status-expense)'
            : 'var(--accent-light)'}
      <article
        class="rounded-[15px] p-3 border"
        style="
          background-color: var(--bg-surface);
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.16));
        "
      >
        <div class="flex items-center justify-between gap-2 mb-1">
          <h3 class="font-display text-xs font-bold" style="color: var(--text-primary);">
            {card.title}
          </h3>
          <span
            class="font-display text-[11px] font-extrabold px-2 py-0.5 rounded-md shrink-0"
            style="
              background-color: var(--bg-elevated);
              color: {badgeColor};
            "
          >
            {card.metric}
          </span>
        </div>
        <p class="text-[11px] leading-snug" style="color: var(--text-secondary);">
          {card.detail}
        </p>
      </article>
    {/each}
  </div>
</div>
