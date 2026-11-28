<script lang="ts">
  import { Spring } from 'svelte/motion';

  interface Props {
    x: number;
    y: number;
    tapping: boolean;
    visible: boolean;
    instant?: boolean;
  }

  let { x, y, tapping, visible, instant = false }: Props = $props();

  const coords = new Spring({ x: 50, y: 24 }, { stiffness: 0.16, damping: 0.72 });

  $effect(() => {
    void coords.set({ x, y }, { instant });
  });
</script>

{#if visible}
  <div
    data-testid="guided-cursor"
    aria-hidden="true"
    class="pointer-events-none absolute z-30 -translate-x-1/2 -translate-y-1/2"
    style="left: {coords.current.x}%; top: {coords.current.y}%;"
  >
    {#if tapping && !instant}
      <span
        class="cursor-ripple absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 w-10 h-10 rounded-full border-2"
        style="
          border-color: var(--accent-light);
          background-color: var(--accent-soft, rgba(157, 141, 241, 0.2));
        "
      ></span>
    {/if}

    <span
      class="relative flex items-center justify-center w-6 h-6 rounded-full border-2 shadow-lg transition-transform duration-150"
      class:scale-90={tapping && !instant}
      style="
        background-color: var(--accent);
        border-color: var(--text-primary);
        box-shadow: 0 4px 16px rgba(0, 0, 0, 0.45), 0 0 14px var(--accent);
      "
    >
      <span
        class="w-2 h-2 rounded-full"
        style="background-color: var(--on-accent, #0B0F17);"
      ></span>
    </span>
  </div>
{/if}

<style>
  .cursor-ripple {
    animation: guided-tap-ripple 0.75s cubic-bezier(0.22, 1, 0.36, 1) infinite;
  }

  @keyframes guided-tap-ripple {
    0% {
      transform: translate(-50%, -50%) scale(0.55);
      opacity: 0.9;
    }
    100% {
      transform: translate(-50%, -50%) scale(1.45);
      opacity: 0;
    }
  }

  @media (prefers-reduced-motion: reduce) {
    .cursor-ripple {
      animation: none !important;
    }
  }
</style>
