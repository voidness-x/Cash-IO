<script lang="ts">
  import { CASHIO_PRESETS, DEFAULT_PRESET_ID } from '../../lib/theme/presets';
  import type { ThemeController } from '../../lib/theme/themeCore';

  interface Props {
    theme: ThemeController;
    compact?: boolean;
  }

  let { theme, compact = false }: Props = $props();

  let isOpen = $state(false);
  let containerEl = $state<HTMLDivElement | null>(null);
  let triggerEl = $state<HTMLButtonElement | null>(null);

  const popoverId = 'cashio-theme-studio-popover';
  const isDefaultTheme = $derived(
    theme.preset.id === DEFAULT_PRESET_ID && theme.mode === 'dark'
  );

  function closePopover(restoreFocus = false): void {
    if (!isOpen) return;
    isOpen = false;
    if (restoreFocus) {
      triggerEl?.focus();
    }
  }

  function togglePopover(): void {
    isOpen = !isOpen;
  }

  $effect(() => {
    if (!isOpen || typeof window === 'undefined') return;

    const handleKeyDown = (event: KeyboardEvent): void => {
      if (event.key === 'Escape') {
        event.preventDefault();
        closePopover(true);
      }
    };

    const handlePointerDown = (event: PointerEvent): void => {
      const target = event.target as Node | null;
      if (containerEl && target && !containerEl.contains(target)) {
        closePopover(false);
      }
    };

    window.addEventListener('keydown', handleKeyDown);
    window.addEventListener('pointerdown', handlePointerDown);

    return () => {
      window.removeEventListener('keydown', handleKeyDown);
      window.removeEventListener('pointerdown', handlePointerDown);
    };
  });
</script>

<div bind:this={containerEl} class="relative">
  <button
    bind:this={triggerEl}
    type="button"
    data-testid="theme-switcher-trigger"
    aria-expanded={isOpen}
    aria-haspopup="dialog"
    aria-controls={popoverId}
    aria-label="Open Theme Studio switcher"
    onclick={togglePopover}
    class="inline-flex items-center gap-2 {compact
      ? 'min-h-[36px] px-2.5 py-1'
      : 'min-h-[40px] px-3 py-1.5'} rounded-full border text-xs font-semibold cursor-pointer transition-[padding,min-height,border-color] duration-200 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
    style="
      background-color: var(--bg-surface);
      border-color: {isOpen
        ? 'var(--accent)'
        : 'var(--border-hairline, rgba(178, 178, 178, 0.17))'};
      color: var(--text-primary);
    "
  >
    <span
      aria-hidden="true"
      class="w-3.5 h-3.5 rounded-full shrink-0 border"
      style="
        background-color: var(--accent);
        border-color: var(--accent-light);
      "
    ></span>
    <span class="hidden sm:inline font-display tracking-tight">Theme</span>
    <svg
      width="14"
      height="14"
      viewBox="0 0 24 24"
      fill="none"
      aria-hidden="true"
      class="shrink-0 transition-transform duration-150"
      style="
        color: var(--text-secondary);
        transform: rotate({isOpen ? '180deg' : '0deg'});
      "
    >
      <path
        d="M6 9L12 15L18 9"
        stroke="currentColor"
        stroke-width="2"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
    </svg>
  </button>

  {#if isOpen}
    <div
      id={popoverId}
      role="dialog"
      aria-label="Cash-IO Theme Studio"
      data-testid="theme-switcher-popover"
      class="fixed inset-x-4 {compact
        ? 'top-[6.5rem]'
        : 'top-[7.5rem]'} max-h-[calc(100vh-8rem)] md:absolute md:inset-x-auto md:right-0 md:top-full md:mt-3 md:w-[392px] md:max-h-[calc(100vh-6rem)] overflow-y-auto rounded-[20px] border p-4 shadow-2xl z-50"
      style="
        background-color: var(--bg-glass, var(--bg-surface));
        backdrop-filter: blur(18px);
        -webkit-backdrop-filter: blur(18px);
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.22));
      "
    >
      <!-- Header + Mode Segmented Toggle -->
      <div class="flex items-center justify-between gap-3 mb-3.5">
        <div class="min-w-0">
          <div
            class="font-display text-sm font-bold leading-tight"
            style="color: var(--text-primary);"
          >
            Theme Studio
          </div>
          <p class="text-xs truncate mt-0.5" style="color: var(--text-secondary);">
            8 official Cash-IO palettes
          </p>
        </div>

        <div
          role="group"
          aria-label="Color appearance mode"
          class="inline-flex items-center p-1 rounded-full border shrink-0"
          style="
            background-color: var(--bg-primary);
            border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
          "
        >
          <button
            type="button"
            data-testid="mode-dark-btn"
            aria-pressed={theme.mode === 'dark'}
            onclick={() => theme.setMode('dark')}
            class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold cursor-pointer transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
            style="
              background-color: {theme.mode === 'dark' ? 'var(--accent)' : 'transparent'};
              color: {theme.mode === 'dark'
                ? 'var(--on-accent, #0B0F17)'
                : 'var(--text-secondary)'};
            "
          >
            <svg width="12" height="12" viewBox="0 0 24 24" fill="none" aria-hidden="true">
              <path
                d="M21 12.79A9 9 0 1 1 11.21 3A7 7 0 0 0 21 12.79Z"
                stroke="currentColor"
                stroke-width="2"
                stroke-linecap="round"
                stroke-linejoin="round"
              />
            </svg>
            Dark
          </button>

          <button
            type="button"
            data-testid="mode-light-btn"
            aria-pressed={theme.mode === 'light'}
            onclick={() => theme.setMode('light')}
            class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold cursor-pointer transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
            style="
              background-color: {theme.mode === 'light' ? 'var(--accent)' : 'transparent'};
              color: {theme.mode === 'light'
                ? 'var(--on-accent, #0B0F17)'
                : 'var(--text-secondary)'};
            "
          >
            <svg width="12" height="12" viewBox="0 0 24 24" fill="none" aria-hidden="true">
              <circle cx="12" cy="12" r="4" stroke="currentColor" stroke-width="2" />
              <path
                d="M12 2V4M12 20V22M4.93 4.93L6.34 6.34M17.66 17.66L19.07 19.07M2 12H4M20 12H22M4.93 19.07L6.34 17.66M17.66 6.34L19.07 4.93"
                stroke="currentColor"
                stroke-width="2"
                stroke-linecap="round"
              />
            </svg>
            Light
          </button>
        </div>
      </div>

      <!-- 8-Preset Grid -->
      <div
        class="grid grid-cols-1 sm:grid-cols-2 gap-2"
        role="group"
        aria-label="Cash-IO theme presets"
      >
        {#each CASHIO_PRESETS as preset (preset.id)}
          {@const active = theme.preset.id === preset.id}
          {@const swatchBg = theme.mode === 'dark' ? preset.darkBg : preset.lightBg}
          {@const swatchAccent = theme.mode === 'dark' ? preset.accent : preset.accentDark}
          <button
            type="button"
            data-testid={`preset-btn-${preset.id}`}
            aria-pressed={active}
            onclick={() => theme.selectPreset(preset.id)}
            class="group relative flex items-start gap-2.5 p-2.5 rounded-[14px] border text-left cursor-pointer transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
            style="
              background-color: {active
                ? 'var(--accent-soft, rgba(157, 141, 241, 0.16))'
                : 'var(--bg-elevated)'};
              border-color: {active
                ? 'var(--accent)'
                : 'var(--border-hairline, rgba(178, 178, 178, 0.16))'};
            "
          >
            <!-- Dual-tone swatch (surface + accent) -->
            <span
              aria-hidden="true"
              class="relative w-7 h-7 rounded-full shrink-0 mt-0.5 border overflow-hidden flex items-center justify-center"
              style="
                background-color: {swatchBg};
                border-color: {swatchAccent};
              "
            >
              <span
                class="w-3.5 h-3.5 rounded-full"
                style="background-color: {swatchAccent};"
              ></span>
            </span>

            <span class="min-w-0 flex-1 pr-5">
              <span
                class="block font-display text-xs font-bold leading-snug truncate"
                style="color: var(--text-primary);"
              >
                {preset.name}
              </span>
              <span
                class="block text-[11px] leading-snug mt-0.5 line-clamp-2"
                style="color: var(--text-secondary);"
              >
                {preset.tagline}
              </span>
            </span>

            {#if active}
              <span
                aria-label="Active preset"
                class="absolute top-2.5 right-2.5 w-4 h-4 rounded-full flex items-center justify-center shrink-0"
                style="
                  background-color: var(--accent);
                  color: var(--on-accent, #0B0F17);
                "
              >
                <svg width="10" height="10" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                  <path
                    d="M5 13L9 17L19 7"
                    stroke="currentColor"
                    stroke-width="3"
                    stroke-linecap="round"
                    stroke-linejoin="round"
                  />
                </svg>
              </span>
            {/if}
          </button>
        {/each}
      </div>

      <!-- Footer Reset Link -->
      <div
        class="mt-3.5 pt-3 border-t flex items-center justify-between gap-2"
        style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));"
      >
        <span class="text-[11px]" style="color: var(--text-muted);">
          Synced with live phone preview
        </span>
        <button
          type="button"
          disabled={isDefaultTheme}
          onclick={() => theme.reset()}
          class="text-xs font-semibold underline-offset-4 hover:underline cursor-pointer disabled:opacity-45 disabled:cursor-default disabled:no-underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          style="color: var(--accent);"
        >
          Reset to Lavender Obsidian
        </button>
      </div>
    </div>
  {/if}
</div>
