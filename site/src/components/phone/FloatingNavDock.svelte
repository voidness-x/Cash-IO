<script lang="ts">
  import { DOCK_TABS, type PhoneTabId } from '../../lib/demo/demoScript';
  import VaultOMark from '../brand/VaultOMark.svelte';

  interface Props {
    activeTab: PhoneTabId;
    onSelect: (tab: PhoneTabId) => void;
    reducedMotion?: boolean;
  }

  let { activeTab, onSelect, reducedMotion = false }: Props = $props();

  const isHomeActive = $derived(activeTab === 'home');
  const tabRefs: Array<HTMLButtonElement | null> = [];

  function handleKeydown(event: KeyboardEvent, currentIndex: number): void {
    if (event.key !== 'ArrowRight' && event.key !== 'ArrowLeft') return;
    event.preventDefault();
    const delta = event.key === 'ArrowRight' ? 1 : -1;
    const nextIndex = (currentIndex + delta + DOCK_TABS.length) % DOCK_TABS.length;
    const nextTab = DOCK_TABS[nextIndex];
    if (nextTab) {
      onSelect(nextTab.id);
      tabRefs[nextIndex]?.focus();
    }
  }
</script>

<div
  role="tablist"
  aria-label="Cash-IO Navigation"
  class="floating-dock relative flex items-center justify-between h-[62px] px-1.5 rounded-[26px] border transition-[border-color,box-shadow,background-color] duration-200"
  style="
    background-color: var(--bg-glass, rgba(22, 29, 43, 0.88));
    border-color: {isHomeActive
      ? 'var(--border-highlight, rgba(157, 141, 241, 0.45))'
      : 'var(--border-hairline, rgba(178, 178, 178, 0.17))'};
    box-shadow: {isHomeActive
      ? '0 10px 26px rgba(0, 0, 0, 0.38), 0 0 18px var(--accent-soft, rgba(157, 141, 241, 0.22))'
      : '0 10px 24px rgba(0, 0, 0, 0.34)'};
  "
>
  {#each DOCK_TABS as tab, index (tab.id)}
    {@const isSelected = activeTab === tab.id}
    {@const isCenter = tab.id === 'home'}
    <button
      bind:this={tabRefs[index]}
      type="button"
      role="tab"
      aria-selected={isSelected}
      tabindex={isSelected ? 0 : -1}
      data-testid="dock-tab-{tab.id}"
      onpointerdown={(event) => event.stopPropagation()}
      onclick={(event) => {
        event.stopPropagation();
        onSelect(tab.id);
      }}
      onkeydown={(event) => handleKeydown(event, index)}
      class="relative flex-1 h-[50px] flex flex-col items-center justify-center gap-0.5 rounded-[18px] cursor-pointer transition-colors duration-200 focus-visible:outline-2 focus-visible:outline-offset-1 focus-visible:outline-[var(--accent)]"
      style="
        background-color: {isSelected ? 'var(--accent-soft, rgba(157, 141, 241, 0.16))' : 'transparent'};
        color: {isSelected ? 'var(--text-primary)' : 'var(--text-muted)'};
      "
    >
      {#if isCenter}
        <span
          class="flex items-center justify-center w-8 h-8 -mt-3 rounded-full border transition-transform duration-200"
          class:scale-105={isSelected}
          style="
            background-color: var(--bg-surface);
            border-color: {isSelected
              ? 'var(--accent)'
              : 'var(--border-hairline, rgba(178, 178, 178, 0.22))'};
            box-shadow: {isSelected
              ? '0 4px 14px var(--accent-soft, rgba(157, 141, 241, 0.35))'
              : '0 4px 10px rgba(0, 0, 0, 0.28)'};
          "
        >
          <VaultOMark size={20} animate={isSelected} {reducedMotion} />
        </span>
      {:else if tab.id === 'wallets'}
        <svg
          width="19"
          height="19"
          viewBox="0 0 24 24"
          fill="none"
          aria-hidden="true"
          class="transition-transform duration-150"
          class:scale-105={isSelected}
          style="color: {isSelected ? 'var(--accent)' : 'var(--text-muted)'};"
        >
          <rect
            x="2.5"
            y="5.5"
            width="19"
            height="13.5"
            rx="3.2"
            stroke="currentColor"
            stroke-width="1.8"
          />
          <path
            d="M15.5 12.25H21.5M16.5 9.75H21.5V14.75H16.5C15.12 14.75 14 13.63 14 12.25C14 10.87 15.12 9.75 16.5 9.75Z"
            stroke="currentColor"
            stroke-width="1.7"
            stroke-linejoin="round"
          />
        </svg>
      {:else if tab.id === 'budgets'}
        <svg
          width="19"
          height="19"
          viewBox="0 0 24 24"
          fill="none"
          aria-hidden="true"
          class="transition-transform duration-150"
          class:scale-105={isSelected}
          style="color: {isSelected ? 'var(--accent)' : 'var(--text-muted)'};"
        >
          <path
            d="M12 3.5V12H20.5C20.5 16.69 16.69 20.5 12 20.5C7.31 20.5 3.5 16.69 3.5 12C3.5 7.31 7.31 3.5 12 3.5Z"
            stroke="currentColor"
            stroke-width="1.8"
            stroke-linejoin="round"
          />
          <path
            d="M14.75 3.95A8.5 8.5 0 0 1 20.05 9.25H14.75V3.95Z"
            stroke="currentColor"
            stroke-width="1.8"
            stroke-linejoin="round"
          />
        </svg>
      {:else if tab.id === 'insights'}
        <svg
          width="19"
          height="19"
          viewBox="0 0 24 24"
          fill="none"
          aria-hidden="true"
          class="transition-transform duration-150"
          class:scale-105={isSelected}
          style="color: {isSelected ? 'var(--accent)' : 'var(--text-muted)'};"
        >
          <path
            d="M4 17.5L9.2 12.3L13 15.6L20 7.5"
            stroke="currentColor"
            stroke-width="1.9"
            stroke-linecap="round"
            stroke-linejoin="round"
          />
          <path
            d="M15.5 7.5H20V12"
            stroke="currentColor"
            stroke-width="1.9"
            stroke-linecap="round"
            stroke-linejoin="round"
          />
        </svg>
      {:else}
        <svg
          width="19"
          height="19"
          viewBox="0 0 24 24"
          fill="none"
          aria-hidden="true"
          class="transition-transform duration-150"
          class:scale-105={isSelected}
          style="color: {isSelected ? 'var(--accent)' : 'var(--text-muted)'};"
        >
          <path
            d="M4 7H14M18 7H20M4 12H8M12 12H20M4 17H13M17 17H20"
            stroke="currentColor"
            stroke-width="1.8"
            stroke-linecap="round"
          />
          <circle cx="16" cy="7" r="2" stroke="currentColor" stroke-width="1.8" />
          <circle cx="10" cy="12" r="2" stroke="currentColor" stroke-width="1.8" />
          <circle cx="15" cy="17" r="2" stroke="currentColor" stroke-width="1.8" />
        </svg>
      {/if}

      <span
        class="text-[10px] leading-none tracking-[0.02em] font-sans"
        class:font-bold={isSelected}
        class:font-semibold={!isSelected}
      >
        {tab.label}
      </span>
    </button>
  {/each}
</div>

<style>
  .floating-dock {
    backdrop-filter: blur(16px);
    -webkit-backdrop-filter: blur(16px);
  }
</style>
