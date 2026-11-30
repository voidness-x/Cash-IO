<script lang="ts">
  import { observeRevealCards } from '../../lib/motion/revealCards';
  import VaultOMark from '../brand/VaultOMark.svelte';

  interface FlowScenario {
    id: 'expense' | 'fx' | 'receipt' | 'goal';
    label: string;
    debitAccount: string;
    debitAmount: string;
    creditAccount: string;
    creditAmount: string;
    activeLayer: 1 | 2 | 3;
    activeStorage: 'sqlite' | 'media' | 'backup';
    cipherNote: string;
    summary: string;
  }

  const SCENARIOS: readonly FlowScenario[] = [
    {
      id: 'expense',
      label: 'Split Expense',
      debitAccount: 'Groceries · Expense',
      debitAmount: '+$42.50',
      creditAccount: 'Checking · Asset',
      creditAmount: '-$42.50',
      activeLayer: 1,
      activeStorage: 'sqlite',
      cipherNote: 'Integer minor units · 4250 / -4250',
      summary: 'Every swipe writes two opposite legs that must sum to zero before SQLite commits.',
    },
    {
      id: 'fx',
      label: 'Multi-Currency FX',
      debitAccount: 'EUR Travel · Asset',
      debitAmount: '+€180.00',
      creditAccount: 'USD Primary · Asset',
      creditAmount: '-$195.40',
      activeLayer: 2,
      activeStorage: 'sqlite',
      cipherNote: 'Lamport CRDT clock · Isolated vault key',
      summary: 'Cross-currency transfers seal inside your vault with zero floating-point drift.',
    },
    {
      id: 'receipt',
      label: 'Receipt Envelope',
      debitAccount: 'Receipt Hash · SHA-256',
      debitAmount: '248 KB',
      creditAccount: 'RAM Buffer · Zeroed',
      creditAmount: '.bin Sealed',
      activeLayer: 2,
      activeStorage: 'media',
      cipherNote: 'AES-256-GCM · Ephemeral RAM decrypt only',
      summary: 'Receipt photos are encrypted into sandboxed .bin envelopes and never touch gallery caches.',
    },
    {
      id: 'goal',
      label: 'Locked Goal Vault',
      debitAccount: 'Emergency Goal · Locked',
      debitAmount: '+$250.00',
      creditAccount: 'Round-Up Pool · Asset',
      creditAmount: '-$250.00',
      activeLayer: 3,
      activeStorage: 'backup',
      cipherNote: 'Pre-OTA .cashio.bak snapshot verified',
      summary: 'Discipline-locked savings vaults guard your goal and auto-snapshot before any OTA patch.',
    },
  ];

  const STORAGE_CAPSULES = [
    {
      id: 'sqlite',
      title: 'SQLite Atomic Ledger',
      meta: '64-bit minor units · Composite indices',
      badge: 'Σ = 0',
    },
    {
      id: 'media',
      title: 'Sandboxed vault_media/*.bin',
      meta: 'Lossless encrypted receipt envelopes',
      badge: 'AES-256',
    },
    {
      id: 'backup',
      title: 'Encrypted .cashio.bak',
      meta: 'Pre-update snapshot & self-healing rollback',
      badge: 'Rollback',
    },
  ] as const;

  let selectedId = $state<FlowScenario['id']>('expense');
  let userPinned = $state(false);
  let sectionContainerEl = $state<HTMLElement | null>(null);

  const activeScenario = $derived(
    SCENARIOS.find((s) => s.id === selectedId) ?? SCENARIOS[0]
  );

  $effect(() => {
    if (!sectionContainerEl) return;
    return observeRevealCards(sectionContainerEl, { staggerMs: 130 });
  });

  $effect(() => {
    if (typeof window === 'undefined' || userPinned) return;
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (reduced) return;

    const timer = window.setInterval(() => {
      const idx = SCENARIOS.findIndex((s) => s.id === selectedId);
      const next = SCENARIOS[(idx + 1) % SCENARIOS.length];
      selectedId = next.id;
    }, 4400);

    return () => window.clearInterval(timer);
  });

  function selectScenario(id: FlowScenario['id']): void {
    selectedId = id;
    userPinned = true;
  }
</script>

<section
  id="flow"
  aria-labelledby="flow-heading"
  class="scroll-mt-20 min-h-[100svh] flex flex-col justify-center py-20 sm:py-24 px-4 sm:px-6 border-t"
  style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));"
>
  <div bind:this={sectionContainerEl} class="max-w-6xl mx-auto w-full">
    <!-- Section Header -->
    <div data-reveal-card class="max-w-2xl mx-auto text-center">
      <p class="text-xs font-bold uppercase tracking-[0.14em]" style="color: var(--accent);">
        Local Data Architecture
      </p>

      <h2
        id="flow-heading"
        class="mt-3 font-display text-3xl sm:text-4xl lg:text-[2.6rem] font-extrabold tracking-tight leading-[1.12] text-balance"
        style="color: var(--text-primary);"
      >
        Inside Cash-IO’s zero-knowledge vault engine.
      </h2>

      <p class="mt-3.5 text-base leading-relaxed" style="color: var(--text-secondary);">
        Select any operation to watch balanced postings pass through the invariant gate, seal inside
        the Rust enclave, and commit strictly to local storage.
      </p>
    </div>

    <!-- Interactive Operation Switcher -->
    <div
      data-reveal-card
      role="group"
      aria-label="Inspect Cash-IO local data flow scenarios"
      class="mt-8 flex flex-wrap items-center justify-center gap-2"
    >
      {#each SCENARIOS as item (item.id)}
        {@const active = selectedId === item.id}
        <button
          type="button"
          data-testid="flow-scenario-{item.id}"
          aria-pressed={active}
          onclick={() => selectScenario(item.id)}
          class="min-h-[38px] px-4 py-1.5 rounded-full border font-display text-xs sm:text-sm font-bold cursor-pointer transition-colors duration-200 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          style="
            background-color: {active ? 'var(--accent)' : 'var(--bg-surface)'};
            color: {active ? 'var(--on-accent, #0B0F17)' : 'var(--text-secondary)'};
            border-color: {active
              ? 'var(--accent-light)'
              : 'var(--border-hairline, rgba(178, 178, 178, 0.18))'};
          "
        >
          {item.label}
        </button>
      {/each}
    </div>

    <!-- Bespoke Cash-IO 3-Stage Cryptographic Vault Blueprint -->
    <div
      data-reveal-card
      data-testid="cashio-flow-diagram"
      class="mt-8 rounded-[28px] border p-6 sm:p-8 lg:p-10 relative overflow-hidden"
      style="
        background-color: var(--bg-surface);
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.18));
      "
    >
      <!-- Subtle blueprint grid glow -->
      <div aria-hidden="true" class="vault-blueprint-bg pointer-events-none absolute inset-0"></div>

      <div class="relative z-10 grid grid-cols-1 lg:grid-cols-[1fr_auto_240px_auto_1fr] items-center gap-6 lg:gap-4">
        <!-- STAGE 1: Balanced Double-Entry Postings (Debit + Credit -> Σ=0 Gate) -->
        <div class="space-y-3">
          <div class="flex items-center justify-between text-[11px] font-mono uppercase tracking-[0.12em]">
            <span style="color: var(--text-muted);">01 · Double-Entry Gate</span>
            <span style="color: var(--accent);">Σ postings = 0</span>
          </div>

          <!-- Debit Leg -->
          <div
            class="rounded-[16px] p-4 border transition-colors duration-300"
            style="
              background-color: var(--bg-primary);
              border-color: var(--border-highlight, var(--accent));
            "
          >
            <div class="flex items-center justify-between gap-2">
              <span class="text-xs font-semibold" style="color: var(--text-secondary);">
                {activeScenario.debitAccount}
              </span>
              <span
                class="font-mono text-sm font-bold"
                style="color: var(--status-income, var(--accent));"
              >
                {activeScenario.debitAmount}
              </span>
            </div>
            <div class="mt-2.5 h-1 rounded-full overflow-hidden" style="background-color: var(--bg-elevated);">
              <div class="leg-bar leg-bar-in h-full w-1/2 rounded-full"></div>
            </div>
          </div>

          <!-- Credit Leg -->
          <div
            class="rounded-[16px] p-4 border transition-colors duration-300"
            style="
              background-color: var(--bg-primary);
              border-color: var(--border-hairline, rgba(178, 178, 178, 0.18));
            "
          >
            <div class="flex items-center justify-between gap-2">
              <span class="text-xs font-semibold" style="color: var(--text-secondary);">
                {activeScenario.creditAccount}
              </span>
              <span
                class="font-mono text-sm font-bold"
                style="color: var(--text-primary);"
              >
                {activeScenario.creditAmount}
              </span>
            </div>
            <div class="mt-2.5 h-1 rounded-full overflow-hidden" style="background-color: var(--bg-elevated);">
              <div class="leg-bar leg-bar-out h-full w-1/2 rounded-full"></div>
            </div>
          </div>

          <p class="text-xs leading-relaxed pt-1" style="color: var(--text-secondary);">
            {activeScenario.summary}
          </p>
        </div>

        <!-- Connector 1 -> 2: Dual Rails Merging Into Core -->
        <div class="hidden lg:flex items-center justify-center w-14 h-36" aria-hidden="true">
          <svg class="w-full h-full overflow-visible" viewBox="0 0 56 144" fill="none">
            <path d="M0,36 C28,36 28,72 56,72" class="circuit-base" />
            <path d="M0,108 C28,108 28,72 56,72" class="circuit-base" />
            <path d="M0,36 C28,36 28,72 56,72" pathLength="100" class="circuit-pulse" />
            <path
              d="M0,108 C28,108 28,72 56,72"
              pathLength="100"
              class="circuit-pulse"
              style="animation-delay: 0.7s;"
            />
          </svg>
        </div>

        <!-- STAGE 2: Concentric Rust Cryptographic Enclave (Signature Cash-IO Vault) -->
        <div class="flex flex-col items-center justify-center py-4 lg:py-0">
          <div class="relative w-[208px] h-[208px] flex items-center justify-center">
            <!-- Concentric Precision SVG Rings -->
            <svg
              class="absolute inset-0 w-full h-full"
              viewBox="0 0 208 208"
              fill="none"
              aria-hidden="true"
            >
              <!-- Ring 3: Outer Lamport CRDT Sync Ring -->
              <circle
                cx="104"
                cy="104"
                r="98"
                class="vault-ring vault-ring-outer"
                class:is-highlighted={activeScenario.activeLayer === 3}
              />
              <!-- Ring 2: Middle AES-256-GCM Cipher Ring -->
              <circle
                cx="104"
                cy="104"
                r="74"
                class="vault-ring vault-ring-mid"
                class:is-highlighted={activeScenario.activeLayer === 2}
              />
              <!-- Ring 1: Inner Argon2id Salt Ring -->
              <circle
                cx="104"
                cy="104"
                r="50"
                class="vault-ring vault-ring-inner"
                class:is-highlighted={activeScenario.activeLayer === 1}
              />
            </svg>

            <!-- Core Badge -->
            <div class="vault-core-pill relative z-10 w-[84px] h-[84px] rounded-full flex flex-col items-center justify-center">
              <VaultOMark size={34} />
              <span
                class="mt-1 font-mono text-[9px] font-bold tracking-wider uppercase"
                style="color: var(--accent);"
              >
                RUST
              </span>
            </div>
          </div>

          <div class="mt-3 text-center">
            <p class="font-display text-sm font-extrabold" style="color: var(--text-primary);">
              cashio_core Enclave
            </p>
            <p class="mt-0.5 text-[11px] font-mono" style="color: var(--accent);">
              Argon2id · AES-256-GCM · CRDT
            </p>
          </div>
        </div>

        <!-- Connector 2 -> 3: Core Fanning Out to 3 Local Sealed Storage Capsules -->
        <div class="hidden lg:flex items-center justify-center w-14 h-44" aria-hidden="true">
          <svg class="w-full h-full overflow-visible" viewBox="0 0 56 176" fill="none">
            <path
              d="M0,88 C28,88 28,28 56,28"
              class="circuit-base"
              class:is-hot={activeScenario.activeStorage === 'sqlite'}
            />
            <path
              d="M0,88 L56,88"
              class="circuit-base"
              class:is-hot={activeScenario.activeStorage === 'media'}
            />
            <path
              d="M0,88 C28,88 28,148 56,148"
              class="circuit-base"
              class:is-hot={activeScenario.activeStorage === 'backup'}
            />
            <path
              d="M0,88 C28,88 28,28 56,28"
              pathLength="100"
              class="circuit-pulse"
              style="animation-delay: 0.25s;"
            />
            <path
              d="M0,88 L56,88"
              pathLength="100"
              class="circuit-pulse"
              style="animation-delay: 0.95s;"
            />
            <path
              d="M0,88 C28,88 28,148 56,148"
              pathLength="100"
              class="circuit-pulse"
              style="animation-delay: 1.55s;"
            />
          </svg>
        </div>

        <!-- STAGE 3: Air-Gapped On-Device Persistence Capsules -->
        <div class="space-y-3">
          <div class="flex items-center justify-between text-[11px] font-mono uppercase tracking-[0.12em]">
            <span style="color: var(--text-muted);">03 · On-Device Vault</span>
            <span style="color: var(--accent);">0 Network Calls</span>
          </div>

          {#each STORAGE_CAPSULES as capsule (capsule.id)}
            {@const isHot = activeScenario.activeStorage === capsule.id}
            <div
              class="rounded-[16px] p-4 border transition-all duration-300"
              style="
                background-color: {isHot ? 'var(--bg-elevated)' : 'var(--bg-primary)'};
                border-color: {isHot
                  ? 'var(--accent)'
                  : 'var(--border-hairline, rgba(178, 178, 178, 0.16))'};
              "
            >
              <div class="flex items-center justify-between gap-2">
                <p class="font-display text-sm font-extrabold" style="color: var(--text-primary);">
                  {capsule.title}
                </p>
                <span
                  class="px-2 py-0.5 rounded-full font-mono text-[10px] font-bold border"
                  style="
                    background-color: {isHot
                      ? 'var(--accent-soft, rgba(157, 141, 241, 0.18))'
                      : 'var(--bg-surface)'};
                    border-color: {isHot
                      ? 'var(--accent)'
                      : 'var(--border-hairline, rgba(178, 178, 178, 0.16))'};
                    color: {isHot ? 'var(--accent)' : 'var(--text-muted)'};
                  "
                >
                  {capsule.badge}
                </span>
              </div>
              <p class="mt-1 text-xs" style="color: var(--text-secondary);">
                {capsule.meta}
              </p>
            </div>
          {/each}
        </div>
      </div>

      <!-- Bottom Zero-Knowledge Verification Telemetry Bar -->
      <div
        class="relative z-10 mt-8 pt-5 border-t flex flex-wrap items-center justify-between gap-3 text-xs font-mono"
        style="
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
          color: var(--text-muted);
        "
      >
        <span style="color: var(--text-secondary);">{activeScenario.cipherNote}</span>
        <span style="color: var(--accent);">Air-Gapped Pocket Enclave · Verified Locally</span>
      </div>
    </div>
  </div>
</section>

<style>
  .vault-blueprint-bg {
    background: radial-gradient(
      ellipse at 50% 45%,
      color-mix(in srgb, var(--accent) 12%, transparent),
      transparent 65%
    );
  }

  .vault-core-pill {
    background-color: var(--bg-primary);
    border: 1.5px solid color-mix(in srgb, var(--accent) 65%, transparent);
    box-shadow:
      0 0 0 8px color-mix(in srgb, var(--accent) 10%, transparent),
      0 18px 44px -14px color-mix(in srgb, var(--accent) 45%, transparent);
  }

  .vault-ring {
    stroke: var(--border-hairline, rgba(178, 178, 178, 0.24));
    stroke-width: 1.25px;
    transform-origin: 104px 104px;
    transition: stroke 260ms ease, stroke-width 260ms ease;
  }

  .vault-ring-outer {
    stroke-dasharray: 18 10 4 10;
  }

  .vault-ring-mid {
    stroke-dasharray: 28 12;
  }

  .vault-ring-inner {
    stroke-dasharray: 12 8;
  }

  .vault-ring.is-highlighted {
    stroke: var(--accent);
    stroke-width: 1.9px;
  }

  .circuit-base {
    stroke: var(--border-hairline, rgba(178, 178, 178, 0.25));
    stroke-width: 1.25px;
    transition: stroke 240ms ease;
  }

  .circuit-base.is-hot {
    stroke: var(--accent);
  }

  .circuit-pulse {
    stroke: var(--accent);
    stroke-width: 2px;
    stroke-linecap: round;
    stroke-dasharray: 14 100;
    stroke-dashoffset: 114;
    opacity: 0;
  }

  .leg-bar {
    background: linear-gradient(90deg, transparent, var(--accent), transparent);
  }

  @media (prefers-reduced-motion: no-preference) {
    .vault-ring-outer {
      animation: vault-orbit-cw 28s linear infinite;
    }

    .vault-ring-mid {
      animation: vault-orbit-ccw 20s linear infinite;
    }

    .vault-ring-inner {
      animation: vault-orbit-cw 14s linear infinite;
    }

    .circuit-pulse {
      opacity: 0.92;
      animation: circuit-travel 2.8s cubic-bezier(0.45, 0, 0.55, 1) infinite;
    }

    .leg-bar-in {
      animation: leg-slide 2.6s ease-in-out infinite;
    }

    .leg-bar-out {
      animation: leg-slide 2.6s ease-in-out 0.35s infinite;
    }
  }

  @keyframes vault-orbit-cw {
    from {
      transform: rotate(0deg);
    }
    to {
      transform: rotate(360deg);
    }
  }

  @keyframes vault-orbit-ccw {
    from {
      transform: rotate(360deg);
    }
    to {
      transform: rotate(0deg);
    }
  }

  @keyframes circuit-travel {
    0% {
      stroke-dashoffset: 114;
    }
    100% {
      stroke-dashoffset: 0;
    }
  }

  @keyframes leg-slide {
    0% {
      transform: translateX(-100%);
    }
    100% {
      transform: translateX(220%);
    }
  }
</style>
