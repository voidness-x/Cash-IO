<script lang="ts">
  import { observeRevealCards } from '../../lib/motion/revealCards';

  interface StackItem {
    id: 'flutter' | 'dart' | 'rust' | 'sqlite' | 'shorebird' | 'github-actions';
    name: string;
    role: string;
    summary: string;
    brandHex: string;
    brandGlow: string;
  }

  const STACK_ITEMS: readonly StackItem[] = [
    {
      id: 'flutter',
      name: 'Flutter',
      role: 'Cross-Platform UI',
      summary: '60fps Impeller rendering, frosted obsidian surfaces, and custom vault painters.',
      brandHex: '#42A5F5',
      brandGlow: 'rgba(66, 165, 245, 0.24)',
    },
    {
      id: 'dart',
      name: 'Dart',
      role: 'Application Logic',
      summary: 'Sound null-safe domain services, isolate crypto bridges, and strict command routing.',
      brandHex: '#00B4AB',
      brandGlow: 'rgba(0, 180, 171, 0.24)',
    },
    {
      id: 'rust',
      name: 'Rust',
      role: 'cashio_core Engine',
      summary: 'Memory-safe Argon2id KDF, AES-256-GCM encryption, and CRDT Lamport sync.',
      brandHex: '#F74C00',
      brandGlow: 'rgba(247, 76, 0, 0.26)',
    },
    {
      id: 'sqlite',
      name: 'SQLite',
      role: 'Atomic Local Ledger',
      summary: 'Encrypted on-device double-entry tables with integer minor-unit precision.',
      brandHex: '#0F80CC',
      brandGlow: 'rgba(15, 128, 204, 0.26)',
    },
    {
      id: 'shorebird',
      name: 'Shorebird',
      role: 'Self-Healing OTA',
      summary: 'Store-independent code push wrapped with invariant-gated automatic rollbacks.',
      brandHex: '#38BDF8',
      brandGlow: 'rgba(56, 189, 248, 0.24)',
    },
    {
      id: 'github-actions',
      name: 'GitHub Actions',
      role: 'Verifiable CI & Releases',
      summary: 'Automated security audits, test matrix gates, and signed SHA-256 APK builds.',
      brandHex: '#2088FF',
      brandGlow: 'rgba(32, 136, 255, 0.26)',
    },
  ];

  let gridEl = $state<HTMLElement | null>(null);
  let isLit = $state(false);

  $effect(() => {
    if (!gridEl) return;
    const container = gridEl;
    const cleanupReveal = observeRevealCards(container, { staggerMs: 220 });

    const cards = Array.from(container.querySelectorAll<HTMLElement>('[data-spot-shell]'));

    const onGridMove = (event: PointerEvent): void => {
      isLit = true;
      for (const shell of cards) {
        const rect = shell.getBoundingClientRect();
        shell.style.setProperty('--card-x', `${Math.round(event.clientX - rect.left)}px`);
        shell.style.setProperty('--card-y', `${Math.round(event.clientY - rect.top)}px`);
      }
    };

    const onGridLeave = (): void => {
      isLit = false;
    };

    container.addEventListener('pointermove', onGridMove);
    container.addEventListener('pointerleave', onGridLeave);

    return () => {
      cleanupReveal();
      container.removeEventListener('pointermove', onGridMove);
      container.removeEventListener('pointerleave', onGridLeave);
    };
  });
</script>

<section
  id="stack"
  data-snap-section
  aria-labelledby="stack-heading"
  class="scroll-mt-20 min-h-[100svh] flex flex-col justify-center py-20 sm:py-24 px-4 sm:px-6 border-t"
  style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));"
>
  <div class="max-w-6xl mx-auto w-full">
    <!-- Section Header -->
    <div class="max-w-2xl mx-auto text-center">
      <p class="text-xs font-bold uppercase tracking-[0.14em]" style="color: var(--accent);">
        Engineering Stack
      </p>

      <h2
        id="stack-heading"
        class="mt-3 font-display text-3xl sm:text-4xl lg:text-[2.6rem] font-extrabold tracking-tight leading-[1.12] text-balance"
        style="color: var(--text-primary);"
      >
        Built with battle-tested native tools.
      </h2>

      <p class="mt-3.5 text-base leading-relaxed" style="color: var(--text-secondary);">
        Move your cursor over each card to illuminate its edges and reveal the official technology
        powering Cash-IO.
      </p>
    </div>

    <!-- 6 Distinct Separated Boxed Cards with Cursor-Tracked Spotlight Borders & Interior Glow -->
    <div
      bind:this={gridEl}
      data-testid="tech-spotlight-grid"
      data-lit={isLit ? '' : undefined}
      class="mt-12 grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-5"
    >
      {#each STACK_ITEMS as item (item.id)}
        <div
          data-spot-shell
          data-reveal-card
          class="spot-card-shell rounded-[22px] p-px"
          class:is-lit={isLit}
          style="
            --brand-hex: {item.brandHex};
            --brand-glow: {item.brandGlow};
          "
        >
          <article
            data-stack-card
            data-testid="tech-logo-card-{item.id}"
            class="tech-logo-card group relative h-full rounded-[21px] p-7 flex flex-col items-start text-left overflow-hidden"
          >
            <!-- Soft cursor-tracking interior radial spotlight -->
            <div aria-hidden="true" class="tile-spotlight pointer-events-none absolute inset-0"></div>

            <div class="relative z-10 w-full flex items-center justify-between gap-3">
              <!-- Official Technology Logo Box (Monochrome -> Official Brand Color on hover) -->
              <div class="tech-logo-box w-14 h-14 rounded-[16px] border flex items-center justify-center shrink-0">
                {#if item.id === 'flutter'}
                  <svg
                    class="tech-brand-svg w-8 h-8"
                    viewBox="0 0 24 24"
                    fill="none"
                    aria-hidden="true"
                  >
                    <path d="M14.314 0L2.3 12L6 15.7L21.684 0H14.314Z" fill="#54C5F8" />
                    <path d="M14.314 11.072L7.857 17.53L11.557 21.23L21.684 11.072H14.314Z" fill="#54C5F8" />
                    <path d="M11.557 21.23L14.314 24H21.684L15.257 17.53L11.557 21.23Z" fill="#01579B" />
                    <path d="M7.857 17.53L11.557 13.83L15.257 17.53L11.557 21.23L7.857 17.53Z" fill="#29B6F6" />
                  </svg>
                {:else if item.id === 'dart'}
                  <svg
                    class="tech-brand-svg w-8 h-8"
                    viewBox="0 0 24 24"
                    fill="none"
                    aria-hidden="true"
                  >
                    <path d="M4.5 6.8L17.6 19.9H10.1L4.5 14.3V6.8Z" fill="#01579B" />
                    <path d="M6.8 4.5H14.3L19.9 10.1V17.6L6.8 4.5Z" fill="#40C4FF" />
                    <path d="M4.5 6.8L6.8 4.5L19.9 17.6L17.6 19.9L4.5 6.8Z" fill="#29B6F6" />
                    <path d="M4.5 6.8L6.8 4.5H13.2L17.6 8.9V19.9L4.5 6.8Z" fill="#00B4AB" fill-opacity="0.72" />
                  </svg>
                {:else if item.id === 'rust'}
                  <svg
                    class="tech-brand-svg w-8 h-8"
                    viewBox="0 0 24 24"
                    fill="none"
                    aria-hidden="true"
                  >
                    <circle cx="12" cy="12" r="8.2" stroke="#F74C00" stroke-width="2.1" />
                    <path
                      d="M12 1.6V4M12 20V22.4M1.6 12H4M20 12H22.4M4.6 4.6L6.3 6.3M17.7 17.7L19.4 19.4M19.4 4.6L17.7 6.3M6.3 17.7L4.6 19.4"
                      stroke="#CE422B"
                      stroke-width="2.1"
                      stroke-linecap="round"
                    />
                    <path
                      d="M8.5 15.8V8.2H12.9C14.4 8.2 15.4 9.1 15.4 10.5C15.4 11.7 14.6 12.5 13.4 12.7L15.6 15.8H13.3L11.4 12.9H10.5V15.8H8.5ZM10.5 11.3H12.5C13.1 11.3 13.5 10.9 13.5 10.4C13.5 9.9 13.1 9.6 12.5 9.6H10.5V11.3Z"
                      fill="#F74C00"
                    />
                  </svg>
                {:else if item.id === 'sqlite'}
                  <svg
                    class="tech-brand-svg w-8 h-8"
                    viewBox="0 0 24 24"
                    fill="none"
                    aria-hidden="true"
                  >
                    <rect x="2.5" y="3" width="14" height="17" rx="3" fill="#003B57" />
                    <path d="M5.5 7.5H13.5M5.5 11.5H11.5M5.5 15.5H10" stroke="#4FC3F7" stroke-width="1.6" stroke-linecap="round" />
                    <path
                      d="M21.5 3.5C17.2 4.6 13.8 8.3 11.9 13.8L10.4 20.8L12.1 20.2C14.1 16.3 16.4 13.8 19.7 11.6C18.1 11.5 16.8 11.9 15.7 12.6C17.8 9.6 20 7.1 21.5 3.5Z"
                      fill="#0F80CC"
                    />
                    <path
                      d="M11.6 19.8C13.2 14.5 16.2 9.4 20.6 4.7"
                      stroke="#81D4FA"
                      stroke-width="1.2"
                      stroke-linecap="round"
                    />
                  </svg>
                {:else if item.id === 'shorebird'}
                  <svg
                    class="tech-brand-svg w-8 h-8"
                    viewBox="0 0 24 24"
                    fill="none"
                    aria-hidden="true"
                  >
                    <path
                      d="M2.5 15.5C5.6 9.8 11.3 6.2 21.2 5.2C18.4 10.6 14.5 14.9 9.2 17.4L2.5 15.5Z"
                      fill="#38BDF8"
                    />
                    <path d="M9.2 17.4L13.5 21L16.1 15.2L9.2 17.4Z" fill="#0284C7" />
                    <path d="M13.8 11.4L21.5 13.5L15.4 15.1L13.8 11.4Z" fill="#00B4D8" />
                  </svg>
                {:else}
                  <svg
                    class="tech-brand-svg w-8 h-8"
                    viewBox="0 0 24 24"
                    fill="none"
                    aria-hidden="true"
                  >
                    <circle cx="12" cy="12" r="9.5" stroke="#2088FF" stroke-width="2" fill="rgba(32, 136, 255, 0.14)" />
                    <path d="M10 8.2L16.2 12L10 15.8V8.2Z" fill="#2088FF" />
                    <circle cx="12" cy="2.5" r="1.6" fill="#79B8FF" />
                    <circle cx="21.5" cy="12" r="1.6" fill="#79B8FF" />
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
              class="relative z-10 mt-6 font-display text-lg font-extrabold tracking-tight"
              style="color: var(--text-primary);"
            >
              {item.name}
            </h3>

            <p class="relative z-10 mt-1.5 text-sm leading-relaxed" style="color: var(--text-secondary);">
              {item.summary}
            </p>
          </article>
        </div>
      {/each}
    </div>
  </div>
</section>

<style>
  /* Individual separated card shell whose 1px border catches the live cursor spotlight.
     Note: transition is inherited from [data-reveal-card] in app.css (includes --spot-a + 1050ms fade-in). */
  .spot-card-shell {
    --spot-a: 0;
    background-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
    background-image: radial-gradient(
      260px circle at var(--card-x, -400px) var(--card-y, -400px),
      color-mix(in srgb, var(--brand-hex) calc(var(--spot-a) * 90%), transparent),
      transparent 72%
    );
  }

  .spot-card-shell.is-lit {
    --spot-a: 1;
  }

  .tech-logo-card {
    background-color: var(--bg-surface);
  }

  .tile-spotlight {
    opacity: 0;
    background: radial-gradient(
      250px circle at var(--card-x, 50%) var(--card-y, 30%),
      var(--brand-glow),
      transparent 72%
    );
    transition: opacity 320ms ease;
  }

  .spot-card-shell:hover .tile-spotlight {
    opacity: 1;
  }

  .tech-logo-box {
    background-color: var(--bg-elevated);
    border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
    transition:
      border-color 280ms ease,
      box-shadow 280ms ease,
      background-color 280ms ease;
  }

  .tech-brand-svg {
    filter: grayscale(100%) saturate(0%) brightness(1.15) contrast(0.95);
    opacity: 0.72;
    transition:
      filter 300ms cubic-bezier(0.22, 1, 0.36, 1),
      opacity 300ms ease,
      transform 300ms cubic-bezier(0.22, 1, 0.36, 1);
  }

  .spot-card-shell:hover .tech-logo-box {
    border-color: var(--brand-hex);
    background-color: color-mix(in srgb, var(--brand-hex) 14%, var(--bg-elevated));
    box-shadow: 0 0 24px var(--brand-glow);
  }

  .spot-card-shell:hover .tech-brand-svg {
    filter: grayscale(0%) saturate(110%) brightness(1) contrast(1);
    opacity: 1;
    transform: scale(1.08);
  }

  @media (prefers-reduced-motion: reduce) {
    .spot-card-shell:hover .tech-brand-svg {
      transform: none;
    }
  }
</style>
