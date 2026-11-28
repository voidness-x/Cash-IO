<script lang="ts">
  import { SAMPLE_LEDGER_DATA } from '../../../lib/demo/sampleData';

  const primaryGoal = SAMPLE_LEDGER_DATA.goals[0];
  let goalLocked = $state<boolean>(primaryGoal.locked);
  let roundUpEnabled = $state<boolean>(primaryGoal.roundUpEnabled);

  const goalPct = Math.round((primaryGoal.saved / primaryGoal.target) * 100);
</script>

<div class="flex flex-col gap-3 px-3.5 pt-2 pb-24" data-testid="screen-budgets">
  <!-- Header -->
  <div class="flex items-center justify-between">
    <div>
      <h2 class="font-display text-lg font-extrabold" style="color: var(--text-primary);">
        Budgets & Goals
      </h2>
      <p class="text-[11px]" style="color: var(--text-secondary);">
        50 / 30 / 20 envelopes & disciplined vaults
      </p>
    </div>
    <span
      class="text-[10px] font-bold px-2.5 py-1 rounded-full"
      style="
        background-color: var(--accent-soft, rgba(157, 141, 241, 0.16));
        color: var(--accent-light);
      "
    >
      50/30/20
    </span>
  </div>

  <!-- 50/30/20 Progress Bars -->
  <section
    class="rounded-[16px] p-3 border flex flex-col gap-2.5"
    style="
      background-color: var(--bg-surface);
      border-color: var(--border-hairline, rgba(178, 178, 178, 0.16));
    "
  >
    {#each SAMPLE_LEDGER_DATA.budgets as item (item.id)}
      {@const pct = Math.min(100, Math.round((item.spent / item.limit) * 100))}
      <div>
        <div class="flex items-center justify-between text-xs mb-1">
          <div class="flex items-center gap-1.5">
            <span
              class="text-[9px] font-bold uppercase px-1.5 py-0.5 rounded-md"
              style="
                background-color: var(--bg-elevated);
                color: var(--accent-light);
              "
            >
              {item.bucket}
            </span>
            <span class="font-bold" style="color: var(--text-primary);">
              {item.name}
            </span>
          </div>
          <span class="text-[11px] font-semibold" style="color: var(--text-secondary);">
            ${item.spent} / ${item.limit}
          </span>
        </div>

        <div
          class="w-full h-2 rounded-full overflow-hidden"
          style="background-color: var(--bg-elevated);"
        >
          <div
            class="h-full rounded-full transition-all duration-300"
            style="
              width: {pct}%;
              background-color: {item.bucket === 'Savings'
                ? 'var(--status-income)'
                : item.bucket === 'Wants'
                  ? 'var(--accent-light)'
                  : 'var(--accent)'};
            "
          ></div>
        </div>
      </div>
    {/each}
  </section>

  <!-- Locked Goal Vault Discipline Card -->
  <section
    class="rounded-[16px] p-3 border"
    style="
      background-color: var(--bg-surface);
      border-color: {goalLocked
        ? 'var(--border-highlight, rgba(157, 141, 241, 0.45))'
        : 'var(--border-hairline, rgba(178, 178, 178, 0.16))'};
    "
  >
    <div class="flex items-center justify-between gap-2 mb-2">
      <div>
        <div class="text-[10px] font-bold uppercase tracking-wider" style="color: var(--accent-light);">
          Locked Goal Vault
        </div>
        <div class="font-display text-sm font-bold" style="color: var(--text-primary);">
          {primaryGoal.name}
        </div>
      </div>

      <button
        type="button"
        role="switch"
        aria-checked={goalLocked}
        aria-label="Toggle Locked Goal Vault discipline"
        data-testid="goal-lock-toggle"
        onclick={() => {
          goalLocked = !goalLocked;
        }}
        class="relative inline-flex items-center w-11 h-6 rounded-full p-0.5 transition-colors duration-200 cursor-pointer shrink-0 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        style="background-color: {goalLocked ? 'var(--accent)' : 'var(--bg-elevated)'};"
      >
        <span
          class="block w-5 h-5 rounded-full transition-transform duration-200 shadow-sm"
          style="
            background-color: {goalLocked ? 'var(--on-accent, #0B0F17)' : 'var(--text-secondary)'};
            transform: translateX({goalLocked ? '20px' : '0px'});
          "
        ></span>
      </button>
    </div>

    <div class="flex items-center justify-between text-[11px] mb-1.5">
      <span style="color: var(--text-secondary);">
        {goalLocked ? 'Withdrawals locked until target met' : 'Flexible withdrawal unlocked'}
      </span>
      <span class="font-display font-bold" style="color: var(--text-primary);">
        ${primaryGoal.saved.toLocaleString('en-US')} / ${primaryGoal.target.toLocaleString('en-US')}
      </span>
    </div>

    <div class="w-full h-2 rounded-full overflow-hidden" style="background-color: var(--bg-elevated);">
      <div
        class="h-full rounded-full"
        style="width: {goalPct}%; background-color: var(--accent);"
      ></div>
    </div>
  </section>

  <!-- Spare-Change Round-Up Simulator -->
  <section
    class="rounded-[16px] p-3 border"
    style="
      background-color: var(--bg-surface);
      border-color: var(--border-hairline, rgba(178, 178, 178, 0.16));
    "
  >
    <div class="flex items-center justify-between gap-2">
      <div>
        <div class="text-xs font-bold" style="color: var(--text-primary);">
          Spare-Change Round-Up
        </div>
        <div class="text-[10px] mt-0.5" style="color: var(--text-secondary);">
          {roundUpEnabled
            ? 'Auto-leg: $80.00 spend + $4.50 -> Goal Vault'
            : 'Round-up sweep paused for everyday cards'}
        </div>
      </div>

      <button
        type="button"
        role="switch"
        aria-checked={roundUpEnabled}
        aria-label="Toggle Spare-Change Round-Up simulator"
        data-testid="roundup-toggle"
        onclick={() => {
          roundUpEnabled = !roundUpEnabled;
        }}
        class="relative inline-flex items-center w-11 h-6 rounded-full p-0.5 transition-colors duration-200 cursor-pointer shrink-0 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        style="background-color: {roundUpEnabled ? 'var(--accent)' : 'var(--bg-elevated)'};"
      >
        <span
          class="block w-5 h-5 rounded-full transition-transform duration-200 shadow-sm"
          style="
            background-color: {roundUpEnabled ? 'var(--on-accent, #0B0F17)' : 'var(--text-secondary)'};
            transform: translateX({roundUpEnabled ? '20px' : '0px'});
          "
        ></span>
      </button>
    </div>
  </section>
</div>
