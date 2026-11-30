<script lang="ts">
  import { observeRevealCards } from '../../lib/motion/revealCards';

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
      summary: 'Every swipe writes two opposite legs that sum to zero before commit.',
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
      summary: 'Cross-currency transfers seal inside your vault with zero float drift.',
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
      summary: 'Receipt photos encrypt into sandboxed .bin files outside gallery caches.',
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
      summary: 'Discipline-locked vaults protect goals and snapshot before any OTA patch.',
    },
  ];

  const CRYPTO_LAYERS = [
    {
      layer: 1 as const,
      name: 'Argon2id KDF',
      detail: '256-bit per-vault salt · 5-strike guard',
      tag: 'KDF',
    },
    {
      layer: 2 as const,
      name: 'AES-256-GCM Seal',
      detail: 'Authenticated encrypt-then-MAC envelope',
      tag: 'AEAD',
    },
    {
      layer: 3 as const,
      name: 'Lamport CRDT Log',
      detail: 'Deterministic offline event ordering',
      tag: 'CRDT',
    },
  ] as const;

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
  let pipelineEl = $state<HTMLElement | null>(null);

  const activeScenario = $derived(
    SCENARIOS.find((s) => s.id === selectedId) ?? SCENARIOS[0]
  );

  $effect(() => {
    if (!pipelineEl) return;
    return observeRevealCards(pipelineEl, { staggerMs: 220 });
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
  data-snap-section
  aria-labelledby="flow-heading"
  class="scroll-mt-20 min-h-[100svh] flex flex-col justify-center py-20 sm:py-24 px-4 sm:px-6 border-t"
  style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));"
>
  <div class="max-w-6xl mx-auto w-full">
    <!-- Section Header -->
    <div class="max-w-2xl mx-auto text-center">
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
        Select any operation to trace how balanced postings clear the invariant gate, seal inside
        the Rust enclave, and commit strictly to local storage.
      </p>
    </div>

    <!-- Interactive Operation Switcher -->
    <div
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

    <!-- 3 Distinct Sectioned Architecture Cards Connected by Orthogonal Cryptographic PCB Buses -->
    <div
      bind:this={pipelineEl}
      data-testid="cashio-flow-diagram"
      class="mt-10 grid grid-cols-1 lg:grid-cols-[1fr_76px_1fr_76px_1fr] items-stretch gap-5 lg:gap-0"
    >
      <!-- SECTION 01: Balanced Double-Entry Gate -->
      <article
        data-reveal-card
        class="rounded-[22px] p-6 border flex flex-col justify-between"
        style="
          background-color: var(--bg-surface);
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.18));
        "
      >
        <div>
          <div class="flex items-center justify-between gap-2 pb-4 border-b" style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));">
            <span class="text-[11px] font-mono font-bold uppercase tracking-[0.12em]" style="color: var(--text-muted);">
              01 · Input Gate
            </span>
            <span
              class="px-2.5 py-0.5 rounded-full font-mono text-[10px] font-bold border"
              style="
                background-color: var(--accent-soft, rgba(157, 141, 241, 0.15));
                border-color: var(--border-highlight, var(--accent));
                color: var(--accent);
              "
            >
              Σ postings = 0
            </span>
          </div>

          <h3 class="mt-4 font-display text-lg font-extrabold tracking-tight" style="color: var(--text-primary);">
            Double-Entry Postings
          </h3>

          <div class="mt-4 space-y-3">
            <!-- Debit Leg -->
            <div
              class="rounded-[14px] p-3.5 border transition-colors duration-300"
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
                  class="font-mono text-xs sm:text-sm font-bold"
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
              class="rounded-[14px] p-3.5 border transition-colors duration-300"
              style="
                background-color: var(--bg-primary);
                border-color: var(--border-hairline, rgba(178, 178, 178, 0.16));
              "
            >
              <div class="flex items-center justify-between gap-2">
                <span class="text-xs font-semibold" style="color: var(--text-secondary);">
                  {activeScenario.creditAccount}
                </span>
                <span class="font-mono text-xs sm:text-sm font-bold" style="color: var(--text-primary);">
                  {activeScenario.creditAmount}
                </span>
              </div>
              <div class="mt-2.5 h-1 rounded-full overflow-hidden" style="background-color: var(--bg-elevated);">
                <div class="leg-bar leg-bar-out h-full w-1/2 rounded-full"></div>
              </div>
            </div>
          </div>
        </div>

        <p
          class="mt-5 pt-4 border-t text-xs leading-relaxed"
          style="
            border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
            color: var(--text-secondary);
          "
        >
          {activeScenario.summary}
        </p>
      </article>

      <!-- Arrow Bridge 1: Orthogonal PCB Ledger Bus + Σ0 Diamond Lock + Stepping Cipher Chevrons -->
      <div
        class="hidden lg:flex items-center justify-center w-[76px] self-center h-44 relative"
        aria-hidden="true"
      >
        <svg class="w-full h-full overflow-visible" viewBox="0 0 80 160" fill="none">
          <polyline points="0,38 18,38 30,50 30,80" class="bus-trace is-active" />
          <polyline points="0,122 18,122 30,110 30,80" class="bus-trace is-active" />
          <line x1="30" y1="80" x2="80" y2="80" class="bus-trace is-active" />

          <polygon points="30,68 42,80 30,92 18,80" class="lock-diamond" />
          <text x="30" y="83.5" text-anchor="middle" class="lock-glyph">Σ0</text>

          <path d="M50,74 L56,80 L50,86" class="bus-chevron bus-chevron-1" />
          <path d="M60,74 L66,80 L60,86" class="bus-chevron bus-chevron-2" />
          <path d="M70,74 L76,80 L70,86" class="bus-chevron bus-chevron-3" />
        </svg>
      </div>

      <!-- SECTION 02: Rust Cryptographic Enclave (Structured 3-Layer Card) -->
      <article
        data-reveal-card
        class="rounded-[22px] p-6 border flex flex-col justify-between"
        style="
          background-color: var(--bg-surface);
          border-color: var(--border-highlight, var(--accent));
        "
      >
        <div>
          <div class="flex items-center justify-between gap-2 pb-4 border-b" style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));">
            <span class="text-[11px] font-mono font-bold uppercase tracking-[0.12em]" style="color: var(--accent);">
              02 · Rust Core
            </span>
            <span
              class="px-2.5 py-0.5 rounded-full font-mono text-[10px] font-bold border"
              style="
                background-color: var(--bg-elevated);
                border-color: var(--border-hairline, rgba(178, 178, 178, 0.2));
                color: var(--text-primary);
              "
            >
              cashio_core
            </span>
          </div>

          <h3 class="mt-4 font-display text-lg font-extrabold tracking-tight" style="color: var(--text-primary);">
            cashio_core Enclave
          </h3>

          <div class="mt-4 space-y-2.5">
            {#each CRYPTO_LAYERS as item (item.layer)}
              {@const isLayerActive = activeScenario.activeLayer === item.layer}
              <div
                class="rounded-[14px] p-3.5 border transition-all duration-300"
                style="
                  background-color: {isLayerActive ? 'var(--bg-elevated)' : 'var(--bg-primary)'};
                  border-color: {isLayerActive
                    ? 'var(--accent)'
                    : 'var(--border-hairline, rgba(178, 178, 178, 0.16))'};
                "
              >
                <div class="flex items-center justify-between gap-2">
                  <div class="inline-flex items-center gap-2">
                    <span
                      aria-hidden="true"
                      class="w-2 h-2 rounded-full transition-colors duration-300"
                      style="
                        background-color: {isLayerActive
                          ? 'var(--accent)'
                          : 'var(--border-hairline, rgba(178, 178, 178, 0.35))'};
                      "
                    ></span>
                    <span class="font-display text-sm font-bold" style="color: var(--text-primary);">
                      {item.name}
                    </span>
                  </div>
                  <span
                    class="px-2 py-0.5 rounded-full font-mono text-[10px] font-bold"
                    style="
                      background-color: {isLayerActive
                        ? 'var(--accent-soft, rgba(157, 141, 241, 0.18))'
                        : 'var(--bg-surface)'};
                      color: {isLayerActive ? 'var(--accent)' : 'var(--text-muted)'};
                    "
                  >
                    {item.tag}
                  </span>
                </div>
                <p class="mt-1 pl-4 text-xs" style="color: var(--text-secondary);">
                  {item.detail}
                </p>
              </div>
            {/each}
          </div>
        </div>

        <p
          class="mt-5 pt-4 border-t text-xs font-mono"
          style="
            border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
            color: var(--accent);
          "
        >
          {activeScenario.cipherNote}
        </p>
      </article>

      <!-- Arrow Bridge 2: Chamfered HSM Storage Bus + Encrypted Block Packet Nodes -->
      <div
        class="hidden lg:flex items-center justify-center w-[76px] self-center h-56 relative"
        aria-hidden="true"
      >
        <svg class="w-full h-full overflow-visible" viewBox="0 0 80 208" fill="none">
          <line x1="0" y1="104" x2="36" y2="104" class="bus-trace is-active" />

          <polyline
            points="36,104 48,92 48,46 60,34 80,34"
            class="bus-trace"
            class:is-active={activeScenario.activeStorage === 'sqlite'}
          />
          <line
            x1="36"
            y1="104"
            x2="80"
            y2="104"
            class="bus-trace"
            class:is-active={activeScenario.activeStorage === 'media'}
          />
          <polyline
            points="36,104 48,116 48,162 60,174 80,174"
            class="bus-trace"
            class:is-active={activeScenario.activeStorage === 'backup'}
          />

          <rect x="10" y="100.5" width="7" height="7" rx="1.5" class="cipher-block block-1" />
          <rect x="24" y="100.5" width="7" height="7" rx="1.5" class="cipher-block block-2" />

          <circle
            cx="74"
            cy="34"
            r="3.5"
            class="seal-node"
            class:is-lit={activeScenario.activeStorage === 'sqlite'}
          />
          <circle
            cx="74"
            cy="104"
            r="3.5"
            class="seal-node"
            class:is-lit={activeScenario.activeStorage === 'media'}
          />
          <circle
            cx="74"
            cy="174"
            r="3.5"
            class="seal-node"
            class:is-lit={activeScenario.activeStorage === 'backup'}
          />
        </svg>
      </div>

      <!-- SECTION 03: Air-Gapped On-Device Sealed Vault -->
      <article
        data-reveal-card
        class="rounded-[22px] p-6 border flex flex-col justify-between"
        style="
          background-color: var(--bg-surface);
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.18));
        "
      >
        <div>
          <div class="flex items-center justify-between gap-2 pb-4 border-b" style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));">
            <span class="text-[11px] font-mono font-bold uppercase tracking-[0.12em]" style="color: var(--text-muted);">
              03 · Local Vault
            </span>
            <span
              class="px-2.5 py-0.5 rounded-full font-mono text-[10px] font-bold border"
              style="
                background-color: var(--accent-soft, rgba(157, 141, 241, 0.15));
                border-color: var(--border-highlight, var(--accent));
                color: var(--accent);
              "
            >
              0 Network Calls
            </span>
          </div>

          <h3 class="mt-4 font-display text-lg font-extrabold tracking-tight" style="color: var(--text-primary);">
            On-Device Persistence
          </h3>

          <div class="mt-4 space-y-2.5">
            {#each STORAGE_CAPSULES as capsule (capsule.id)}
              {@const isHot = activeScenario.activeStorage === capsule.id}
              <div
                class="rounded-[14px] p-3.5 border transition-all duration-300"
                style="
                  background-color: {isHot ? 'var(--bg-elevated)' : 'var(--bg-primary)'};
                  border-color: {isHot
                    ? 'var(--accent)'
                    : 'var(--border-hairline, rgba(178, 178, 178, 0.16))'};
                "
              >
                <div class="flex items-center justify-between gap-2">
                  <p class="font-display text-sm font-bold" style="color: var(--text-primary);">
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

        <p
          class="mt-5 pt-4 border-t text-xs font-mono"
          style="
            border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
            color: var(--text-muted);
          "
        >
          Air-gapped sandbox · Verified locally
        </p>
      </article>
    </div>
  </div>
</section>

<style>
  .bus-trace {
    stroke: var(--border-hairline, rgba(178, 178, 178, 0.24));
    stroke-width: 1.4px;
    stroke-linecap: square;
    stroke-linejoin: miter;
    transition: stroke 260ms ease, stroke-width 260ms ease;
  }

  .bus-trace.is-active {
    stroke: color-mix(in srgb, var(--accent) 72%, var(--border-hairline, rgba(178, 178, 178, 0.3)));
    stroke-width: 1.7px;
  }

  .lock-diamond {
    fill: var(--bg-primary);
    stroke: var(--accent);
    stroke-width: 1.6px;
  }

  .lock-glyph {
    fill: var(--accent);
    font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
    font-size: 9px;
    font-weight: 800;
  }

  .bus-chevron {
    stroke: var(--accent);
    stroke-width: 1.8px;
    stroke-linecap: round;
    stroke-linejoin: round;
    opacity: 0.22;
  }

  .cipher-block {
    fill: var(--accent);
    opacity: 0.24;
  }

  .seal-node {
    fill: var(--bg-primary);
    stroke: var(--border-hairline, rgba(178, 178, 178, 0.35));
    stroke-width: 1.5px;
    transition: fill 260ms ease, stroke 260ms ease;
  }

  .seal-node.is-lit {
    fill: var(--accent);
    stroke: var(--accent-light, var(--accent));
  }

  .leg-bar {
    background: linear-gradient(90deg, transparent, var(--accent), transparent);
  }

  @media (prefers-reduced-motion: no-preference) {
    .bus-chevron-1 {
      animation: step-beacon 1.8s ease-in-out 0s infinite;
    }

    .bus-chevron-2 {
      animation: step-beacon 1.8s ease-in-out 0.28s infinite;
    }

    .bus-chevron-3 {
      animation: step-beacon 1.8s ease-in-out 0.56s infinite;
    }

    .block-1 {
      animation: step-beacon 1.8s ease-in-out 0.15s infinite;
    }

    .block-2 {
      animation: step-beacon 1.8s ease-in-out 0.5s infinite;
    }

    .seal-node.is-lit {
      animation: seal-pulse 1.8s ease-in-out 0.85s infinite;
    }

    .leg-bar-in {
      animation: leg-slide 2.6s ease-in-out infinite;
    }

    .leg-bar-out {
      animation: leg-slide 2.6s ease-in-out 0.35s infinite;
    }
  }

  @keyframes step-beacon {
    0%,
    100% {
      opacity: 0.2;
    }
    45% {
      opacity: 1;
    }
  }

  @keyframes seal-pulse {
    0%,
    100% {
      opacity: 0.65;
    }
    50% {
      opacity: 1;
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
