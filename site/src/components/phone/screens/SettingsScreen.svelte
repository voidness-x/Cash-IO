<script lang="ts">
  import { CASHIO_PRESETS } from '../../../lib/theme/presets';
  import type { ThemeController } from '../../../lib/theme/themeCore';

  interface Props {
    theme: ThemeController;
  }

  let { theme }: Props = $props();

  const vaultProfiles = [
    { id: 'personal', label: 'Personal', badge: 'Primary · SQLCipher' },
    { id: 'business', label: 'Business', badge: 'Studio Ops' },
    { id: 'decoy', label: 'Decoy', badge: 'Deniable PIN' },
  ] as const;

  type VaultProfileId = (typeof vaultProfiles)[number]['id'];
  let activeVault = $state<VaultProfileId>('personal');
</script>

<div class="flex flex-col gap-3 px-3.5 pt-2 pb-24" data-testid="screen-settings">
  <!-- Header -->
  <div class="flex items-center justify-between">
    <div>
      <h2 class="font-display text-lg font-extrabold" style="color: var(--text-primary);">
        Settings
      </h2>
      <p class="text-[11px]" style="color: var(--text-secondary);">
        Vault sovereignty & Theme Studio
      </p>
    </div>
    <span
      class="text-[10px] font-bold px-2 py-1 rounded-full border"
      style="
        background-color: var(--bg-surface);
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
        color: var(--accent-light);
      "
    >
      SQLCipher v4
    </span>
  </div>

  <!-- Multi-Vault Switcher -->
  <section
    class="rounded-[16px] p-3 border"
    style="
      background-color: var(--bg-surface);
      border-color: var(--border-hairline, rgba(178, 178, 178, 0.16));
    "
  >
    <div class="flex items-center justify-between mb-2">
      <span
        class="text-[10px] font-bold uppercase tracking-[0.12em]"
        style="color: var(--text-secondary);"
      >
        Multi-Vault Switcher
      </span>
      <span class="text-[10px] font-semibold" style="color: var(--accent-light);">
        Isolated Keys
      </span>
    </div>

    <div class="grid grid-cols-3 gap-1.5" role="group" aria-label="Vault profile switcher">
      {#each vaultProfiles as profile (profile.id)}
        {@const selected = activeVault === profile.id}
        <button
          type="button"
          aria-pressed={selected}
          onclick={() => {
            activeVault = profile.id;
          }}
          class="rounded-[12px] px-2 py-2 border text-center cursor-pointer transition-colors"
          style="
            background-color: {selected
              ? 'var(--accent-soft, rgba(157, 141, 241, 0.16))'
              : 'var(--bg-elevated)'};
            border-color: {selected
              ? 'var(--accent)'
              : 'var(--border-hairline, rgba(178, 178, 178, 0.14))'};
          "
        >
          <div class="font-display text-xs font-bold" style="color: var(--text-primary);">
            {profile.label}
          </div>
          <div class="text-[9px] mt-0.5 truncate" style="color: var(--text-secondary);">
            {profile.badge}
          </div>
        </button>
      {/each}
    </div>
  </section>

  <!-- Mini Theme Studio -->
  <section
    class="rounded-[16px] p-3 border"
    style="
      background-color: var(--bg-surface);
      border-color: var(--border-hairline, rgba(178, 178, 178, 0.16));
    "
  >
    <div class="flex items-center justify-between mb-2">
      <div>
        <div
          class="text-[10px] font-bold uppercase tracking-[0.12em]"
          style="color: var(--text-secondary);"
        >
          Theme Studio
        </div>
        <div class="text-xs font-bold mt-0.5" style="color: var(--text-primary);">
          {theme.preset.name}
        </div>
      </div>

      <button
        type="button"
        onclick={() => theme.toggleMode()}
        class="px-2.5 py-1 rounded-full text-[10px] font-bold border cursor-pointer transition-colors"
        style="
          background-color: var(--bg-elevated);
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.2));
          color: var(--text-primary);
        "
      >
        {theme.mode === 'dark' ? 'Dark Mode' : 'Light Mode'}
      </button>
    </div>

    <div class="grid grid-cols-4 gap-2" role="group" aria-label="Theme presets">
      {#each CASHIO_PRESETS as preset (preset.id)}
        {@const isCurrent = theme.preset.id === preset.id}
        <button
          type="button"
          aria-label={`Select ${preset.name} theme`}
          aria-pressed={isCurrent}
          onclick={() => theme.selectPreset(preset.id)}
          class="flex flex-col items-center gap-1 p-1.5 rounded-[12px] border cursor-pointer transition-transform active:scale-95"
          style="
            background-color: var(--bg-elevated);
            border-color: {isCurrent
              ? 'var(--accent)'
              : 'var(--border-hairline, rgba(178, 178, 178, 0.14))'};
          "
        >
          <span
            class="w-6 h-6 rounded-full border-2"
            style="
              background-color: {preset.accent};
              border-color: {isCurrent ? 'var(--text-primary)' : 'transparent'};
            "
          ></span>
          <span
            class="text-[9px] font-semibold truncate w-full text-center"
            style="color: var(--text-secondary);"
          >
            {preset.name.split(' ')[0]}
          </span>
        </button>
      {/each}
    </div>
  </section>

  <!-- Signed OTA Update Status -->
  <section
    class="rounded-[16px] p-3 border flex items-center justify-between gap-2"
    style="
      background-color: var(--bg-surface);
      border-color: var(--border-hairline, rgba(178, 178, 178, 0.16));
    "
  >
    <div class="flex items-center gap-2.5 min-w-0">
      <span
        class="w-8 h-8 rounded-[10px] flex items-center justify-center shrink-0"
        style="
          background-color: var(--accent-soft, rgba(157, 141, 241, 0.16));
          color: var(--accent-light);
        "
      >
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" aria-hidden="true">
          <path
            d="M12 3L5 6V12C5 16.5 8 20.3 12 21.5C16 20.3 19 16.5 19 12V6L12 3Z"
            stroke="currentColor"
            stroke-width="1.9"
            stroke-linejoin="round"
          />
          <path
            d="M9.2 12.2L11.2 14.2L15.2 10.2"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
          />
        </svg>
      </span>
      <div class="min-w-0">
        <div class="text-xs font-bold" style="color: var(--text-primary);">
          Signed OTA Release
        </div>
        <div class="text-[10px]" style="color: var(--text-secondary);">
          Ed25519 signature verified
        </div>
      </div>
    </div>

    <span
      class="font-display text-[11px] font-bold px-2 py-1 rounded-full shrink-0"
      style="
        background-color: var(--bg-elevated);
        color: var(--accent-light);
      "
    >
      v3.3.0 • Verified
    </span>
  </section>
</div>
