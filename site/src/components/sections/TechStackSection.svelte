<script lang="ts">
  import { loadGsapScrollTrigger } from '../../lib/motion/loadScrollTrigger';

  interface StackItem {
    id: 'flutter' | 'rust' | 'sqlite' | 'shorebird' | 'github-actions';
    name: string;
    role: string;
    summary: string;
    specs: readonly string[];
    spanClass: string;
  }

  const PIPELINE_STAGES = [
    {
      step: '01',
      layer: 'Presentation',
      tech: 'Flutter & Dart',
      detail: '60fps UI & Custom Painters',
    },
    {
      step: '02',
      layer: 'Domain / Crypto',
      tech: 'Rust (cashio_core)',
      detail: 'Argon2id + AES-256-GCM + CRDT',
    },
    {
      step: '03',
      layer: 'Persistence',
      tech: 'SQLite',
      detail: 'Atomic Zero-Sum Ledger',
    },
    {
      step: '04',
      layer: 'Signed Delivery',
      tech: 'Shorebird & GitHub Actions',
      detail: 'CI Audit + OTA + Signed APKs',
    },
  ] as const;

  const STACK_ITEMS: readonly StackItem[] = [
    {
      id: 'flutter',
      name: 'Flutter & Dart',
      role: 'Presentation Layer',
      summary:
        '60fps cross-platform UI crafted with the Lavender Obsidian design system, hardware-accelerated shaders, and custom painters for financial graphs and vault indicators.',
      specs: ['60fps Impeller UI', 'Lavender Obsidian Tokens', 'Custom Painters'],
      spanClass: 'md:col-span-3',
    },
    {
      id: 'rust',
      name: 'Rust (cashio_core)',
      role: 'Cryptographic & Ledger Core',
      summary:
        'Memory-safe native engine executing Argon2id key derivation, authenticated AES-256-GCM vault encryption, and deterministic CRDT Lamport sync without GC pauses.',
      specs: ['Argon2id KDF', 'AES-256-GCM', 'CRDT Lamport Sync'],
      spanClass: 'md:col-span-3',
    },
    {
      id: 'sqlite',
      name: 'SQLite',
      role: 'Encrypted Local Persistence',
      summary:
        'Atomic double-entry ledger stored locally with integer minor-unit precision and composite indices for sub-millisecond multi-currency balance queries.',
      specs: ['Atomic Double-Entry', 'Integer Minor Units', 'Composite Indices'],
      spanClass: 'md:col-span-2',
    },
    {
      id: 'shorebird',
      name: 'Shorebird',
      role: 'Self-Healing OTA',
      summary:
        'Store-independent over-the-air code push wrapped with invariant-gated rollbacks so patches never compromise vault integrity.',
      specs: ['Store-Independent OTA', 'Invariant-Gated Rollback'],
      spanClass: 'md:col-span-2',
    },
    {
      id: 'github-actions',
      name: 'GitHub Actions & Releases',
      role: 'Verifiable Supply Chain',
      summary:
        'Automated CI lint and test matrix, DevSecOps static auditing, and reproducible signed APK distribution with published SHA-256 digests.',
      specs: ['CI Lint & Test Matrix', 'DevSecOps Audit', 'Signed APKs'],
      spanClass: 'md:col-span-2',
    },
  ];

  let gridEl = $state<HTMLElement | null>(null);

  $effect(() => {
    if (typeof window === 'undefined' || !gridEl) return;

    const triggerEl = gridEl;
    const cards = Array.from(triggerEl.querySelectorAll<HTMLElement>('[data-stack-card]'));
    if (cards.length === 0) return;

    let cancelled = false;
    let mm: { revert: () => void } | undefined;

    void loadGsapScrollTrigger()
      .then(({ gsap }) => {
        if (cancelled) return;

        const matchMedia = gsap.matchMedia();
        mm = matchMedia;

        matchMedia.add('(prefers-reduced-motion: no-preference)', () => {
          gsap.fromTo(
            cards,
            { y: 18 },
            {
              y: 0,
              duration: 0.45,
              stagger: 0.06,
              ease: 'power2.out',
              scrollTrigger: {
                trigger: triggerEl,
                start: 'top 85%',
                once: true,
              },
            }
          );
        });
      })
      .catch(() => {});

    return () => {
      cancelled = true;
      mm?.revert();
    };
  });
</script>

<section
  id="stack"
  aria-labelledby="stack-heading"
  class="scroll-mt-24 py-16 sm:py-24 px-4 sm:px-6 border-t"
  style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));"
>
  <div class="max-w-6xl mx-auto">
    <!-- Section Header -->
    <div class="max-w-2xl">
      <p
        class="inline-flex items-center gap-2 px-3 py-1 rounded-full border text-xs font-bold uppercase tracking-[0.12em]"
        style="
          background-color: var(--bg-surface);
          border-color: var(--border-highlight, var(--accent));
          color: var(--accent);
        "
      >
        <span class="w-1.5 h-1.5 rounded-full" style="background-color: var(--accent);"></span>
        Engineering Stack
      </p>

      <h2
        id="stack-heading"
        class="mt-4 font-display text-3xl sm:text-4xl lg:text-[2.65rem] font-extrabold tracking-tight leading-[1.12] text-balance"
        style="color: var(--text-primary);"
      >
        Native precision from UI pixels down to disk bytes.
      </h2>

      <p
        class="mt-3.5 text-base sm:text-lg leading-relaxed"
        style="color: var(--text-secondary);"
      >
        Cash-IO pairs a fluid Flutter interface with a Rust cryptographic core, an atomic SQLite
        ledger, and verifiable CI-signed Android releases.
      </p>
    </div>

    <!-- Animated Architecture Data-Flow Pipeline -->
    <div
      aria-label="Architecture data-flow pipeline"
      class="mt-10 rounded-[22px] p-5 sm:p-6 border"
      style="
        background-color: var(--bg-surface);
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
      "
    >
      <div class="flex flex-wrap items-center justify-between gap-2 mb-4">
        <span
          class="text-xs font-bold uppercase tracking-[0.12em]"
          style="color: var(--text-muted);"
        >
          Architecture Data-Flow Pipeline
        </span>
        <span
          class="inline-flex items-center gap-1.5 text-xs font-mono font-semibold"
          style="color: var(--accent);"
        >
          <span class="w-1.5 h-1.5 rounded-full" style="background-color: var(--accent);"></span>
          100% Local Execution Boundary
        </span>
      </div>

      <ol class="grid grid-cols-1 lg:grid-cols-[1fr_auto_1fr_auto_1fr_auto_1fr] items-center gap-3 list-none p-0 m-0">
        {#each PIPELINE_STAGES as stage, index (stage.step)}
          <li
            class="rounded-[16px] p-4 border"
            style="
              background-color: var(--bg-elevated);
              border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
            "
          >
            <div class="flex items-center justify-between gap-2">
              <span
                class="text-[11px] font-mono font-bold"
                style="color: var(--accent);"
              >
                {stage.step} · {stage.layer}
              </span>
            </div>
            <p
              class="mt-1.5 font-display text-sm font-extrabold tracking-tight"
              style="color: var(--text-primary);"
            >
              {stage.tech}
            </p>
            <p class="mt-0.5 text-xs" style="color: var(--text-secondary);">
              {stage.detail}
            </p>
          </li>

          {#if index < PIPELINE_STAGES.length - 1}
            <li aria-hidden="true" class="flex items-center justify-center">
              <!-- Desktop horizontal animated data-flow rail -->
              <div class="hidden lg:flex items-center relative w-9 h-4">
                <span
                  class="w-full h-[2px] rounded-full opacity-40"
                  style="background-color: var(--accent);"
                ></span>
                <span
                  class="pipeline-pulse-x absolute left-0 w-2.5 h-2.5 rounded-full"
                  style="background-color: var(--accent-light, var(--accent));"
                ></span>
              </div>

              <!-- Mobile vertical animated data-flow rail -->
              <div class="flex lg:hidden items-center justify-center relative h-6 w-4">
                <span
                  class="h-full w-[2px] rounded-full opacity-40"
                  style="background-color: var(--accent);"
                ></span>
                <span
                  class="pipeline-pulse-y absolute top-0 w-2 h-2 rounded-full"
                  style="background-color: var(--accent-light, var(--accent));"
                ></span>
              </div>
            </li>
          {/if}
        {/each}
      </ol>
    </div>

    <!-- 5-Tool Bento Grid -->
    <div bind:this={gridEl} class="mt-6 grid grid-cols-1 md:grid-cols-6 gap-5">
      {#each STACK_ITEMS as item (item.id)}
        <article
          data-stack-card
          class="stack-card {item.spanClass} rounded-[22px] p-6 border flex flex-col justify-between transition-colors duration-200"
          style="
            background-color: var(--bg-surface);
            border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
          "
        >
          <div>
            <div class="flex items-center justify-between gap-3">
              <div
                class="w-11 h-11 rounded-[14px] border flex items-center justify-center shrink-0"
                style="
                  background-color: var(--accent-soft, rgba(157, 141, 241, 0.16));
                  border-color: var(--border-highlight, var(--accent));
                  color: var(--accent);
                "
              >
                {#if item.id === 'flutter'}
                  <svg width="22" height="22" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                    <path
                      d="M14.5 3L5.5 12L8.3 14.8L20 3H14.5ZM14.5 11.2L9.7 16L14.5 20.8H20L15.2 16L20 11.2H14.5Z"
                      stroke="currentColor"
                      stroke-width="1.8"
                      stroke-linejoin="round"
                    />
                  </svg>
                {:else if item.id === 'rust'}
                  <svg width="22" height="22" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                    <circle cx="12" cy="12" r="7" stroke="currentColor" stroke-width="1.9" />
                    <circle cx="12" cy="12" r="2.6" stroke="currentColor" stroke-width="1.9" />
                    <path
                      d="M12 2.5V5M12 19V21.5M2.5 12H5M19 12H21.5M5.3 5.3L7.1 7.1M16.9 16.9L18.7 18.7M18.7 5.3L16.9 7.1M7.1 16.9L5.3 18.7"
                      stroke="currentColor"
                      stroke-width="1.8"
                      stroke-linecap="round"
                    />
                  </svg>
                {:else if item.id === 'sqlite'}
                  <svg width="22" height="22" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                    <ellipse cx="12" cy="6" rx="7.5" ry="3" stroke="currentColor" stroke-width="1.9" />
                    <path
                      d="M4.5 6V12C4.5 13.7 7.9 15 12 15C16.1 15 19.5 13.7 19.5 12V6"
                      stroke="currentColor"
                      stroke-width="1.9"
                    />
                    <path
                      d="M4.5 12V18C4.5 19.7 7.9 21 12 21C16.1 21 19.5 19.7 19.5 18V12"
                      stroke="currentColor"
                      stroke-width="1.9"
                    />
                  </svg>
                {:else if item.id === 'shorebird'}
                  <svg width="22" height="22" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                    <path
                      d="M4 15.5C6.5 10.5 11.5 7 19.5 6.5C17.5 11.5 14 15.5 9.5 17.5L4 15.5Z"
                      stroke="currentColor"
                      stroke-width="1.9"
                      stroke-linejoin="round"
                    />
                    <path
                      d="M9.5 17.5L13 20.5M14.5 11.5L19.5 14"
                      stroke="currentColor"
                      stroke-width="1.9"
                      stroke-linecap="round"
                    />
                  </svg>
                {:else}
                  <svg width="22" height="22" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                    <circle cx="6.5" cy="6.5" r="2.5" stroke="currentColor" stroke-width="1.9" />
                    <circle cx="17.5" cy="17.5" r="2.5" stroke="currentColor" stroke-width="1.9" />
                    <circle cx="17.5" cy="6.5" r="2.5" stroke="currentColor" stroke-width="1.9" />
                    <path
                      d="M6.5 9V17.5H15M17.5 9V15"
                      stroke="currentColor"
                      stroke-width="1.9"
                      stroke-linecap="round"
                      stroke-linejoin="round"
                    />
                  </svg>
                {/if}
              </div>

              <span
                class="text-[11px] font-bold uppercase tracking-[0.11em]"
                style="color: var(--text-muted);"
              >
                {item.role}
              </span>
            </div>

            <h3
              class="mt-4 font-display text-xl font-extrabold tracking-tight"
              style="color: var(--text-primary);"
            >
              {item.name}
            </h3>

            <p class="mt-2 text-sm leading-relaxed" style="color: var(--text-secondary);">
              {item.summary}
            </p>
          </div>

          <ul class="mt-5 flex flex-wrap gap-2 list-none p-0 m-0">
            {#each item.specs as spec (spec)}
              <li
                class="px-2.5 py-1 rounded-full border text-[11px] font-mono font-semibold"
                style="
                  background-color: var(--bg-elevated);
                  border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
                  color: var(--text-primary);
                "
              >
                {spec}
              </li>
            {/each}
          </ul>
        </article>
      {/each}
    </div>
  </div>
</section>

<style>
  .stack-card {
    will-change: transform;
  }

  .pipeline-pulse-x,
  .pipeline-pulse-y {
    will-change: transform, opacity;
    opacity: 0.85;
  }

  @media (prefers-reduced-motion: no-preference) {
    .pipeline-pulse-x {
      animation: flow-x 2.2s cubic-bezier(0.4, 0, 0.2, 1) infinite;
    }

    .pipeline-pulse-y {
      animation: flow-y 2.2s cubic-bezier(0.4, 0, 0.2, 1) infinite;
    }
  }

  @keyframes flow-x {
    0% {
      transform: translateX(0);
      opacity: 0;
    }
    20% {
      opacity: 1;
    }
    80% {
      opacity: 1;
    }
    100% {
      transform: translateX(26px);
      opacity: 0;
    }
  }

  @keyframes flow-y {
    0% {
      transform: translateY(0);
      opacity: 0;
    }
    20% {
      opacity: 1;
    }
    80% {
      opacity: 1;
    }
    100% {
      transform: translateY(16px);
      opacity: 0;
    }
  }
</style>
