<script lang="ts">
  import { observeRevealCards } from '../../lib/motion/revealCards';

  interface SecurityPillar {
    id: 'invariant' | 'enclaves' | 'lockout' | 'ota-snapshots';
    badge: string;
    title: string;
    callout: string;
    description: string;
    guarantees: readonly string[];
    spanClass: string;
  }

  const SECURITY_PILLARS: readonly SecurityPillar[] = [
    {
      id: 'invariant',
      badge: 'Accounting Integrity',
      title: 'Strict Double-Entry Invariant',
      callout: 'Σ postings = 0',
      description:
        'Every transaction writes balanced debit and credit legs in exact integer minor units — eliminating IEEE-754 floating-point drift and rejecting unbalanced commits at the engine layer.',
      guarantees: [
        'Zero floating-point drift via 64-bit integer minor units',
        'Atomic SQLite transaction boundary enforces Σ postings = 0',
        'Split legs and spare-change round-ups reconcile deterministically',
      ],
      spanClass: 'md:col-span-7',
    },
    {
      id: 'enclaves',
      badge: 'Key Derivation & Isolation',
      title: 'Multi-Vault Enclaves & BIP-39',
      callout: '256-bit Salt · 12-Word CSPRNG',
      description:
        'Each vault derives an isolated encryption key using 256-bit cryptographic salts with PBKDF2/Argon2id hardening and offline 12-word BIP-39 CSPRNG recovery phrases.',
      guarantees: [
        'Per-vault 256-bit random salts & Argon2id / PBKDF2 KDF',
        '12-word CSPRNG BIP-39 recovery phrases generated strictly offline',
        'Zero server-side key escrow or account recovery backdoors',
      ],
      spanClass: 'md:col-span-5',
    },
    {
      id: 'lockout',
      badge: 'Physical Defense',
      title: '5-Strike Brute-Force Lockout & Decoy Vaults',
      callout: '5-Strike / 30s Lockout',
      description:
        'Repeated unlock failures trigger an enforced 30-second hardware lockout penalty, while optional Decoy Vaults and automatic clipboard sanitization protect credentials under coercion.',
      guarantees: [
        '5-strike brute-force throttle with 30s hardware lockout penalty',
        'Plausible-deniability Decoy Vaults under alternate passcodes',
        'Automatic clipboard sanitization after copying secrets',
      ],
      spanClass: 'md:col-span-5',
    },
    {
      id: 'ota-snapshots',
      badge: 'Resilience & Supply Chain',
      title: 'Self-Healing OTA & .cashio.bak Snapshots',
      callout: 'SHA-256 · .cashio.bak',
      description:
        'Origin-pinned updates and signed APK artifacts verify SHA-256 integrity before execution, backed by automatic invariant rollback and encrypted .cashio.bak local backup snapshots.',
      guarantees: [
        'Origin-pinned delivery with strict SHA-256 verification',
        'Automatic rollback if ledger invariants fail post-patch',
        'Encrypted .cashio.bak snapshots for air-gapped device migration',
      ],
      spanClass: 'md:col-span-7',
    },
  ];

  let gridEl = $state<HTMLElement | null>(null);

  $effect(() => {
    if (!gridEl) return;
    return observeRevealCards(gridEl, { staggerMs: 260 });
  });
</script>

<section
  id="security"
  data-snap-section
  aria-labelledby="security-heading"
  class="scroll-mt-20 min-h-[100svh] flex flex-col justify-center py-20 sm:py-24 px-4 sm:px-6 border-t"
  style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));"
>
  <div class="max-w-6xl mx-auto w-full">
    <!-- Section Header -->
    <div class="flex flex-col lg:flex-row lg:items-end justify-between gap-5">
      <div class="max-w-2xl">
        <p class="text-xs font-bold uppercase tracking-[0.14em]" style="color: var(--accent);">
          Security Architecture
        </p>

        <h2
          id="security-heading"
          class="mt-3 font-display text-3xl sm:text-4xl lg:text-[2.5rem] font-extrabold tracking-tight leading-[1.12] text-balance"
          style="color: var(--text-primary);"
        >
          Cryptographic guarantees you can audit line by line.
        </h2>

        <p class="mt-3 text-base leading-relaxed" style="color: var(--text-secondary);">
          No cloud login, no bank-credential scraping, no third-party telemetry SDKs. Every layer
          assumes a hostile network and verifies math locally.
        </p>
      </div>

      <a
        href="https://github.com/voidness-x/Cash-IO/blob/main/SECURITY.md"
        target="_blank"
        rel="noopener noreferrer"
        class="inline-flex items-center justify-center gap-2 self-start lg:self-auto min-h-[42px] px-4 py-2 rounded-full border text-sm font-bold font-display transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        style="
          background-color: var(--bg-surface);
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.2));
          color: var(--text-primary);
        "
      >
        <svg
          width="15"
          height="15"
          viewBox="0 0 24 24"
          fill="none"
          aria-hidden="true"
          style="color: var(--accent);"
        >
          <path
            d="M12 3L5 6V12C5 16.5 8 20.3 12 21.5C16 20.3 19 16.5 19 12V6L12 3Z"
            stroke="currentColor"
            stroke-width="2"
            stroke-linejoin="round"
          />
          <path
            d="M9.5 12.2L11.3 14L14.8 10.2"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
          />
        </svg>
        Read SECURITY.md
      </a>
    </div>

    <!-- High-Trust Obsidian Bento Grid (Fades in one-by-one on scroll) -->
    <div bind:this={gridEl} class="mt-9 grid grid-cols-1 md:grid-cols-12 gap-5">
      {#each SECURITY_PILLARS as pillar (pillar.id)}
        <article
          data-reveal-card
          data-testid="security-card-{pillar.id}"
          class="{pillar.spanClass} rounded-[22px] p-6 sm:p-7 border flex flex-col justify-between"
          style="
            background-color: var(--bg-surface);
            border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
          "
        >
          <div>
            <div class="flex flex-wrap items-center justify-between gap-2.5">
              <div class="inline-flex items-center gap-2.5">
                <span
                  class="w-9 h-9 rounded-[12px] border flex items-center justify-center shrink-0"
                  style="
                    background-color: var(--accent-soft, rgba(157, 141, 241, 0.16));
                    border-color: var(--border-highlight, var(--accent));
                    color: var(--accent);
                  "
                >
                  {#if pillar.id === 'invariant'}
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                      <path
                        d="M5 7H19M7 12H17M9 17H15"
                        stroke="currentColor"
                        stroke-width="2"
                        stroke-linecap="round"
                      />
                    </svg>
                  {:else if pillar.id === 'enclaves'}
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                      <rect
                        x="4.5"
                        y="10.5"
                        width="15"
                        height="10"
                        rx="2.5"
                        stroke="currentColor"
                        stroke-width="1.9"
                      />
                      <path
                        d="M8 10.5V7.5C8 5.3 9.8 3.5 12 3.5C14.2 3.5 16 5.3 16 7.5V10.5"
                        stroke="currentColor"
                        stroke-width="1.9"
                        stroke-linecap="round"
                      />
                    </svg>
                  {:else if pillar.id === 'lockout'}
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                      <path
                        d="M12 3L5 6V12C5 16.5 8 20.3 12 21.5C16 20.3 19 16.5 19 12V6L12 3Z"
                        stroke="currentColor"
                        stroke-width="1.9"
                        stroke-linejoin="round"
                      />
                      <path
                        d="M12 8.5V12.5M12 15.5H12.01"
                        stroke="currentColor"
                        stroke-width="2.1"
                        stroke-linecap="round"
                      />
                    </svg>
                  {:else}
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                      <path
                        d="M4 12A8 8 0 0 1 18.6 7.4M20 12A8 8 0 0 1 5.4 16.6"
                        stroke="currentColor"
                        stroke-width="1.9"
                        stroke-linecap="round"
                      />
                      <path
                        d="M18.8 3.8V7.6H15M5.2 20.2V16.4H9"
                        stroke="currentColor"
                        stroke-width="1.9"
                        stroke-linecap="round"
                        stroke-linejoin="round"
                      />
                    </svg>
                  {/if}
                </span>

                <span
                  class="text-xs font-bold uppercase tracking-[0.11em]"
                  style="color: var(--text-muted);"
                >
                  {pillar.badge}
                </span>
              </div>

              <span
                class="px-3 py-1 rounded-full border font-mono text-xs font-bold"
                style="
                  background-color: var(--bg-elevated);
                  border-color: var(--border-highlight, var(--accent));
                  color: var(--accent);
                "
              >
                {pillar.callout}
              </span>
            </div>

            <h3
              class="mt-4 font-display text-xl sm:text-2xl font-extrabold tracking-tight"
              style="color: var(--text-primary);"
            >
              {pillar.title}
            </h3>

            <p
              class="mt-2 text-sm sm:text-[15px] leading-relaxed"
              style="color: var(--text-secondary);"
            >
              {pillar.description}
            </p>
          </div>

          <ul
            class="mt-5 pt-4 border-t space-y-2 list-none p-0 m-0"
            style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));"
          >
            {#each pillar.guarantees as line (line)}
              <li class="flex items-start gap-2.5 text-sm" style="color: var(--text-primary);">
                <svg
                  width="15"
                  height="15"
                  viewBox="0 0 24 24"
                  fill="none"
                  aria-hidden="true"
                  class="shrink-0 mt-0.5"
                  style="color: var(--accent);"
                >
                  <path
                    d="M5 13L9.5 17.5L19 7.5"
                    stroke="currentColor"
                    stroke-width="2.4"
                    stroke-linecap="round"
                    stroke-linejoin="round"
                  />
                </svg>
                <span>{line}</span>
              </li>
            {/each}
          </ul>
        </article>
      {/each}
    </div>
  </div>
</section>
