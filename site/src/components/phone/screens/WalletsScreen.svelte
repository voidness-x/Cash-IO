<script lang="ts">
  import { SAMPLE_LEDGER_DATA, type SampleWallet } from '../../../lib/demo/sampleData';

  type VaultFilter = 'All' | 'Personal' | 'Business' | 'Emergency';
  const filters: readonly VaultFilter[] = ['All', 'Personal', 'Business', 'Emergency'];

  let selectedVault = $state<VaultFilter>('All');

  const visibleWallets = $derived<readonly SampleWallet[]>(
    selectedVault === 'All'
      ? SAMPLE_LEDGER_DATA.wallets
      : SAMPLE_LEDGER_DATA.wallets.filter((w) => w.vault === selectedVault)
  );
</script>

<div class="flex flex-col gap-3 px-3.5 pt-2 pb-24" data-testid="screen-wallets">
  <!-- Header -->
  <div class="flex items-center justify-between">
    <div>
      <h2 class="font-display text-lg font-extrabold" style="color: var(--text-primary);">
        Wallets
      </h2>
      <p class="text-[11px]" style="color: var(--text-secondary);">
        Multi-currency integer-math accounts
      </p>
    </div>
    <span
      class="text-[10px] font-bold px-2.5 py-1 rounded-full border"
      style="
        background-color: var(--bg-surface);
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
        color: var(--accent-light);
      "
    >
      USD · EUR · IQD
    </span>
  </div>

  <!-- Vault Isolation Banner -->
  <div
    class="rounded-[14px] p-2.5 border flex items-start gap-2.5"
    style="
      background-color: var(--accent-soft, rgba(157, 141, 241, 0.14));
      border-color: var(--border-highlight, rgba(157, 141, 241, 0.35));
    "
  >
    <span
      class="mt-0.5 flex items-center justify-center w-6 h-6 rounded-lg shrink-0"
      style="background-color: var(--accent); color: var(--on-accent, #0B0F17);"
    >
      <svg width="13" height="13" viewBox="0 0 24 24" fill="none" aria-hidden="true">
        <path
          d="M12 3L4.5 6.2V11.8C4.5 16.45 7.66 20.68 12 22C16.34 20.68 19.5 16.45 19.5 11.8V6.2L12 3Z"
          stroke="currentColor"
          stroke-width="2.1"
          stroke-linejoin="round"
        />
        <path
          d="M9.2 12.2L11.1 14.1L15 10.2"
          stroke="currentColor"
          stroke-width="2.1"
          stroke-linecap="round"
          stroke-linejoin="round"
        />
      </svg>
    </span>
    <div>
      <div class="text-xs font-bold" style="color: var(--text-primary);">
        Cryptographic Vault Isolation
      </div>
      <p class="text-[10px] leading-snug mt-0.5" style="color: var(--text-secondary);">
        Each vault runs its own SQLCipher keyspace — balances never leak across profiles.
      </p>
    </div>
  </div>

  <!-- Vault Filter Pills -->
  <div class="flex items-center gap-1.5 overflow-x-auto pb-0.5" role="group" aria-label="Vault filter">
    {#each filters as vault (vault)}
      {@const active = selectedVault === vault}
      <button
        type="button"
        aria-pressed={active}
        onclick={() => {
          selectedVault = vault;
        }}
        class="px-2.5 py-1 rounded-full text-[11px] font-bold border transition-colors duration-150 cursor-pointer shrink-0"
        style="
          background-color: {active ? 'var(--accent)' : 'var(--bg-surface)'};
          color: {active ? 'var(--on-accent, #0B0F17)' : 'var(--text-secondary)'};
          border-color: {active ? 'var(--accent)' : 'var(--border-hairline, rgba(178, 178, 178, 0.17))'};
        "
      >
        {vault}
      </button>
    {/each}
  </div>

  <!-- Multi-Currency Account Cards -->
  <div class="flex flex-col gap-2">
    {#each visibleWallets as wallet (wallet.id)}
      {@const isLiability = wallet.type === 'Liability'}
      <article
        class="rounded-[16px] p-3 border"
        style="
          background-color: var(--bg-surface);
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.16));
        "
      >
        <div class="flex items-start justify-between gap-2">
          <div class="flex items-center gap-2.5 min-w-0">
            <span
              class="w-9 h-9 rounded-[12px] flex items-center justify-center font-display text-[11px] font-extrabold shrink-0"
              style="
                background-color: var(--bg-elevated);
                color: var(--accent-light);
              "
            >
              {wallet.currency}
            </span>
            <div class="min-w-0">
              <div class="text-xs font-bold truncate" style="color: var(--text-primary);">
                {wallet.name}
              </div>
              <div class="flex items-center gap-1.5 mt-0.5">
                <span
                  class="text-[9px] font-bold uppercase px-1.5 py-0.5 rounded-md"
                  style="
                    background-color: {isLiability
                      ? 'rgba(239, 68, 68, 0.14)'
                      : 'var(--accent-soft, rgba(157, 141, 241, 0.16))'};
                    color: {isLiability ? 'var(--status-expense)' : 'var(--status-income)'};
                  "
                >
                  {wallet.type}
                </span>
                <span class="text-[10px]" style="color: var(--text-muted);">
                  {wallet.vault} Vault
                </span>
              </div>
            </div>
          </div>

          <div
            class="font-display text-sm font-extrabold shrink-0"
            style="color: {isLiability ? 'var(--status-expense)' : 'var(--text-primary)'};"
          >
            {wallet.balanceFormatted}
          </div>
        </div>
      </article>
    {/each}
  </div>
</div>
