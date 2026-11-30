<script lang="ts">
  import { observeRevealCards } from '../../lib/motion/revealCards';
  import VaultOMark from '../brand/VaultOMark.svelte';

  const FLOW_SOURCES = [
    { id: 'wallets', label: 'Multi-Currency Wallets', y: 20, delay: '0s' },
    { id: 'postings', label: 'Balanced Postings (Σ=0)', y: 60, delay: '0.42s' },
    { id: 'receipts', label: 'Encrypted Receipts (.bin)', y: 100, delay: '0.84s' },
    { id: 'envelopes', label: '50/30/20 Envelopes', y: 140, delay: '1.26s' },
    { id: 'goals', label: 'Locked Goal Vaults', y: 180, delay: '0.18s' },
    { id: 'roundups', label: 'Spare-Change Round-Up', y: 220, delay: '0.62s' },
  ] as const;

  let hoveredIndex = $state<number | null>(null);
  let sectionContainerEl = $state<HTMLElement | null>(null);

  $effect(() => {
    if (!sectionContainerEl) return;
    return observeRevealCards(sectionContainerEl, { staggerMs: 140 });
  });
</script>

<section
  id="flow"
  aria-labelledby="flow-heading"
  class="scroll-mt-20 min-h-[100svh] flex flex-col justify-center py-20 sm:py-24 px-4 sm:px-6 border-t"
  style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));"
>
  <div bind:this={sectionContainerEl} class="max-w-6xl mx-auto w-full">
    <!-- Section Header -->
    <div data-reveal-card class="max-w-2xl mx-auto lg:mx-0 text-center lg:text-left">
      <p class="text-xs font-bold uppercase tracking-[0.14em]" style="color: var(--accent);">
        Local Data Architecture
      </p>

      <h2
        id="flow-heading"
        class="mt-3 font-display text-3xl sm:text-4xl lg:text-[2.6rem] font-extrabold tracking-tight leading-[1.12] text-balance"
        style="color: var(--text-primary);"
      >
        From every ledger event to your encrypted pocket.
      </h2>

      <p class="mt-3.5 text-base leading-relaxed" style="color: var(--text-secondary);">
        Every wallet transfer, split receipt, and savings goal converges locally through the Rust
        cryptographic core into an atomic SQLite ledger — never crossing an external server.
      </p>
    </div>

    <!-- Enjaz-Inspired 7-Column Converging Cubic-Bezier Flow Diagram -->
    <div
      data-reveal-card
      data-testid="cashio-flow-diagram"
      class="mt-14 lg:mt-20 flex flex-col items-center lg:grid lg:grid-cols-[max-content_minmax(96px,1.4fr)_auto_minmax(56px,1fr)_auto_minmax(56px,1fr)_auto] lg:items-center gap-0"
    >
      <!-- 1. Left Input Sources (6 interactive rows, h-10 each, matching 40px SVG spacing) -->
      <ul
        aria-label="Cash-IO financial input streams"
        class="w-full max-w-sm lg:w-auto flex flex-wrap justify-center gap-2 lg:block lg:space-y-0 list-none p-0 m-0"
      >
        {#each FLOW_SOURCES as source, idx (source.id)}
          <li
            onmouseenter={() => (hoveredIndex = idx)}
            onmouseleave={() => (hoveredIndex = null)}
            class="flow-source-row lg:h-10 px-3 py-1.5 lg:px-0 lg:py-0 rounded-full lg:rounded-none border lg:border-0 flex items-center lg:justify-end gap-3 text-xs sm:text-sm font-medium transition-colors duration-200 cursor-default"
            class:is-active={hoveredIndex === idx}
          >
            <span>{source.label}</span>
            <span
              aria-hidden="true"
              class="flow-dot hidden lg:inline-block w-[6px] h-[6px] rounded-full shrink-0 transition-colors duration-200"
            ></span>
          </li>
        {/each}
      </ul>

      <!-- 2. Converging Cubic-Bezier SVG Fan (Desktop) -->
      <div class="hidden lg:block relative h-[240px] w-full" aria-hidden="true">
        <svg
          class="w-full h-full overflow-visible"
          viewBox="0 0 100 240"
          preserveAspectRatio="none"
          fill="none"
        >
          {#each FLOW_SOURCES as source, idx (source.id)}
            <path
              d="M0,{source.y} C55,{source.y} 45,120 100,120"
              class="fan-base"
              class:is-hovered={hoveredIndex === idx}
              vector-effect="non-scaling-stroke"
            />
          {/each}

          {#each FLOW_SOURCES as source (source.id)}
            <path
              d="M0,{source.y} C55,{source.y} 45,120 100,120"
              pathLength="100"
              class="fan-run"
              style="animation-delay: {source.delay};"
              vector-effect="non-scaling-stroke"
            />
          {/each}
        </svg>
      </div>

      <!-- Mobile Vertical Connector Into Core -->
      <div class="flow-link-v flex lg:hidden my-2" aria-hidden="true">
        <span class="pulse-y"></span>
      </div>

      <!-- 3. Node 1: cashio_core (Hot Hero 76px Ring with Double Accent Halo) -->
      <div class="relative flex flex-col items-center">
        <div class="node-ring node-ring-hot w-[76px] h-[76px] rounded-full flex items-center justify-center">
          <VaultOMark size={34} />
        </div>
        <div class="mt-3 lg:mt-0 lg:absolute lg:top-[calc(100%+16px)] lg:whitespace-nowrap text-center">
          <p class="font-display text-sm font-extrabold" style="color: var(--text-primary);">
            cashio_core
          </p>
          <p class="text-[11px] font-mono mt-0.5" style="color: var(--accent);">
            Rust · Argon2id + AES
          </p>
        </div>
      </div>

      <!-- 4. Connector 1: Core -> SQLite -->
      <div class="flow-link-h hidden lg:block" aria-hidden="true">
        <span class="pulse-x" style="animation-delay: 0.45s;"></span>
      </div>
      <div class="flow-link-v flex lg:hidden my-2" aria-hidden="true">
        <span class="pulse-y" style="animation-delay: 0.45s;"></span>
      </div>

      <!-- 5. Node 2: SQLite Atomic Ledger (58px Ring) -->
      <div class="relative flex flex-col items-center">
        <div class="node-ring w-[58px] h-[58px] rounded-full flex items-center justify-center">
          <svg
            width="24"
            height="24"
            viewBox="0 0 24 24"
            fill="none"
            aria-hidden="true"
            style="color: var(--text-primary);"
          >
            <ellipse cx="12" cy="6" rx="7.5" ry="3" stroke="currentColor" stroke-width="1.8" />
            <path
              d="M4.5 6V12C4.5 13.7 7.9 15 12 15C16.1 15 19.5 13.7 19.5 12V6"
              stroke="currentColor"
              stroke-width="1.8"
            />
            <path
              d="M4.5 12V18C4.5 19.7 7.9 21 12 21C16.1 21 19.5 19.7 19.5 18V12"
              stroke="currentColor"
              stroke-width="1.8"
            />
          </svg>
        </div>
        <div class="mt-3 lg:mt-0 lg:absolute lg:top-[calc(100%+16px)] lg:whitespace-nowrap text-center">
          <p class="font-display text-sm font-extrabold" style="color: var(--text-primary);">
            SQLite Vault
          </p>
          <p class="text-[11px] font-mono mt-0.5" style="color: var(--text-muted);">
            Atomic Σ=0 Ledger
          </p>
        </div>
      </div>

      <!-- 6. Connector 2: SQLite -> Your Pocket -->
      <div class="flow-link-h hidden lg:block" aria-hidden="true">
        <span class="pulse-x" style="animation-delay: 1.1s;"></span>
      </div>
      <div class="flow-link-v flex lg:hidden my-2" aria-hidden="true">
        <span class="pulse-y" style="animation-delay: 1.1s;"></span>
      </div>

      <!-- 7. Node 3: Your Pocket (Air-Gapped Android Device, 58px Ring) -->
      <div class="relative flex flex-col items-center">
        <div class="node-ring w-[58px] h-[58px] rounded-full flex items-center justify-center">
          <svg
            width="24"
            height="24"
            viewBox="0 0 24 24"
            fill="none"
            aria-hidden="true"
            style="color: var(--accent);"
          >
            <rect
              x="6.5"
              y="2.5"
              width="11"
              height="19"
              rx="2.6"
              stroke="currentColor"
              stroke-width="1.8"
            />
            <path
              d="M10.5 18H13.5"
              stroke="currentColor"
              stroke-width="1.9"
              stroke-linecap="round"
            />
          </svg>
        </div>
        <div class="mt-3 lg:mt-0 lg:absolute lg:top-[calc(100%+16px)] lg:whitespace-nowrap text-center">
          <p class="font-display text-sm font-extrabold" style="color: var(--text-primary);">
            Your Pocket
          </p>
          <p class="text-[11px] font-mono mt-0.5" style="color: var(--text-muted);">
            100% Air-Gapped
          </p>
        </div>
      </div>
    </div>

    <!-- Bottom Caption Spacer on Desktop (for absolute node labels) -->
    <div
      data-reveal-card
      class="mt-10 lg:mt-24 pt-6 border-t flex flex-wrap items-center justify-between gap-4 text-xs"
      style="
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));
        color: var(--text-muted);
      "
    >
      <span>Zero cloud intermediaries · Hardware-backed local enclave</span>
      <span class="font-mono" style="color: var(--accent);">Hover any input stream to trace its path</span>
    </div>
  </div>
</section>

<style>
  .flow-source-row {
    color: var(--text-secondary);
    border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
    background-color: var(--bg-surface);
  }

  @media (min-width: 1024px) {
    .flow-source-row {
      background-color: transparent;
    }
  }

  .flow-source-row.is-active {
    color: var(--text-primary);
  }

  .flow-dot {
    background-color: var(--border-hairline, rgba(178, 178, 178, 0.45));
  }

  .flow-source-row.is-active .flow-dot {
    background-color: var(--accent);
    box-shadow: 0 0 10px var(--accent);
  }

  .fan-base {
    stroke: var(--border-hairline, rgba(178, 178, 178, 0.25));
    stroke-width: 1px;
    transition: stroke 220ms ease, stroke-width 220ms ease;
  }

  .fan-base.is-hovered {
    stroke: var(--accent);
    stroke-width: 1.6px;
  }

  .fan-run {
    stroke: var(--accent);
    stroke-width: 1.75px;
    stroke-linecap: round;
    stroke-dasharray: 10 100;
    stroke-dashoffset: 110;
    opacity: 0;
  }

  .node-ring {
    background-color: var(--bg-surface);
    border: 1px solid var(--border-hairline, rgba(178, 178, 178, 0.28));
  }

  .node-ring-hot {
    border-color: color-mix(in srgb, var(--accent) 68%, transparent);
    box-shadow:
      0 0 0 7px color-mix(in srgb, var(--accent) 12%, transparent),
      0 20px 48px -14px color-mix(in srgb, var(--accent) 45%, transparent);
  }

  .flow-link-h {
    position: relative;
    height: 1px;
    width: 100%;
    background-color: var(--border-hairline, rgba(178, 178, 178, 0.25));
    overflow: hidden;
  }

  .pulse-x {
    position: absolute;
    inset-block: 0;
    left: 0;
    width: 28%;
    background: linear-gradient(90deg, transparent, var(--accent), transparent);
    transform: translateX(-110%);
  }

  .flow-link-v {
    position: relative;
    width: 1px;
    height: 36px;
    background-color: var(--border-hairline, rgba(178, 178, 178, 0.25));
    overflow: hidden;
  }

  .pulse-y {
    position: absolute;
    inset-inline: 0;
    top: 0;
    height: 35%;
    background: linear-gradient(180deg, transparent, var(--accent), transparent);
    transform: translateY(-110%);
  }

  @media (prefers-reduced-motion: no-preference) {
    .fan-run {
      opacity: 0.92;
      animation: fan-flow 3.6s cubic-bezier(0.45, 0, 0.55, 1) infinite;
    }

    .pulse-x {
      animation: link-pulse-x 3.4s cubic-bezier(0.45, 0, 0.55, 1) infinite;
    }

    .pulse-y {
      animation: link-pulse-y 3.4s cubic-bezier(0.45, 0, 0.55, 1) infinite;
    }
  }

  @keyframes fan-flow {
    0% {
      stroke-dashoffset: 110;
    }
    100% {
      stroke-dashoffset: 0;
    }
  }

  @keyframes link-pulse-x {
    0% {
      transform: translateX(-110%);
    }
    100% {
      transform: translateX(420%);
    }
  }

  @keyframes link-pulse-y {
    0% {
      transform: translateY(-110%);
    }
    100% {
      transform: translateY(380%);
    }
  }
</style>
