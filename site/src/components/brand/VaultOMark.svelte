<script lang="ts">
  interface Props {
    size?: number;
    animate?: boolean;
    reducedMotion?: boolean;
  }

  let { size = 28, animate = true, reducedMotion = false }: Props = $props();

  const shouldSpin = $derived(animate && !reducedMotion);
</script>

<svg
  width={size}
  height={size}
  viewBox="0 0 100 100"
  fill="none"
  aria-hidden="true"
  class="vault-o-mark shrink-0"
  class:vault-o-spinning={shouldSpin}
>
  <!-- 270-degree main vault ring arc matching lib/core/widgets/cashio_logo.dart -->
  <path
    d="M 89.45 64.40 A 42 42 0 1 1 59.88 9.18"
    stroke="var(--accent)"
    stroke-width="16"
    stroke-linecap="round"
  />
  <!-- 60-degree luminous accent highlight arc -->
  <path
    d="M 69.68 12.90 A 42 42 0 0 1 91.99 50.71"
    stroke="var(--accent-light)"
    stroke-width="16"
    stroke-linecap="round"
  />
  <!-- Center focal pivot dot -->
  <circle cx="50" cy="50" r="8.8" fill="var(--accent-light)" />
</svg>

<style>
  .vault-o-mark {
    transform-origin: center;
    will-change: transform;
  }

  .vault-o-spinning {
    animation: vault-o-spin 4.2s linear infinite;
  }

  @keyframes vault-o-spin {
    from {
      transform: rotate(0deg);
    }
    to {
      transform: rotate(360deg);
    }
  }

  @media (prefers-reduced-motion: reduce) {
    .vault-o-spinning {
      animation: none !important;
    }
  }
</style>
