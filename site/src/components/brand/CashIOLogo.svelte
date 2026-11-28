<script lang="ts">
  interface Props {
    size?: 'sm' | 'md' | 'lg';
    showSubtitle?: boolean;
  }

  let { size = 'md', showSubtitle = false }: Props = $props();

  const sizeConfig = {
    sm: {
      wordmark: 'text-[1.125rem] leading-none',
      subtitle: 'text-[0.625rem] tracking-[0.14em]',
      gap: 'gap-1',
    },
    md: {
      wordmark: 'text-[1.625rem] leading-none',
      subtitle: 'text-[0.6875rem] tracking-[0.15em]',
      gap: 'gap-1.5',
    },
    lg: {
      wordmark: 'text-[2.25rem] leading-none',
      subtitle: 'text-[0.75rem] tracking-[0.16em]',
      gap: 'gap-2',
    },
  } as const;

  const activeSize = $derived(sizeConfig[size]);
</script>

<div class="inline-flex flex-col items-center select-none {activeSize.gap}">
  <span
    class="font-display font-extrabold tracking-[0.09em] {activeSize.wordmark}"
    style="color: var(--text-primary);"
  >CASH-I<span style="color: var(--accent);">O</span></span>

  {#if showSubtitle}
    <span
      class="font-sans font-bold uppercase {activeSize.subtitle}"
      style="color: var(--text-secondary);"
    >
      AIR-GAPPED ZERO-KNOWLEDGE LEDGER
    </span>
  {/if}
</div>
