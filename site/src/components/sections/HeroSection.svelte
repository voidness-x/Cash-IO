<script lang="ts">
  import type { ReleaseInfo } from '../../lib/releases/githubReleases';
  import CashIOLogo from '../brand/CashIOLogo.svelte';

  interface Props {
    release: ReleaseInfo | null;
  }

  let { release: _release }: Props = $props();
</script>

<section
  id="top"
  data-snap-section
  aria-labelledby="hero-heading"
  class="relative min-h-[100svh] overflow-hidden flex flex-col justify-center pt-28 pb-16 sm:pt-24 sm:pb-20 px-4 sm:px-6"
>
  <!-- Ambient Radial Accent Glow synced to active --accent token -->
  <div
    aria-hidden="true"
    class="hero-ambient-glow pointer-events-none absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 w-[720px] max-w-[140vw] h-[440px] rounded-full blur-3xl opacity-25"
  ></div>

  <div class="relative max-w-4xl mx-auto flex flex-col items-center text-center">
    <!-- Clean Wordmark Eyebrow (zero blinking badge clutter) -->
    <div class="reveal-in" style="--reveal-i: 0;">
      <CashIOLogo size="lg" showSubtitle={true} />
    </div>

    <!-- Main Headline -->
    <h1
      id="hero-heading"
      class="reveal-in mt-7 font-display text-4xl sm:text-5xl lg:text-6xl font-extrabold tracking-tight leading-[1.06] max-w-3xl text-balance"
      style="--reveal-i: 1; color: var(--text-primary);"
    >
      Air-Gapped. Zero-Knowledge.
      <span style="color: var(--accent);">Double-Entry.</span>
    </h1>

    <!-- Concise Value Prop -->
    <p
      class="reveal-in mt-6 text-base sm:text-lg leading-relaxed max-w-2xl"
      style="--reveal-i: 2; color: var(--text-secondary);"
    >
      An offline-first personal finance vault for Android backed by an encrypted SQLite ledger and
      a deterministic Rust cryptographic core — engineered so your financial life never leaves your
      pocket.
    </p>

    <!-- Single Clean Action Pair -->
    <div
      class="reveal-in mt-10 flex flex-col sm:flex-row items-stretch sm:items-center justify-center gap-3.5 w-full sm:w-auto"
      style="--reveal-i: 3;"
    >
      <a
        href="#download"
        data-testid="hero-download-cta"
        class="inline-flex items-center justify-center gap-2 min-h-[48px] px-7 py-3 rounded-full font-display text-sm sm:text-base font-bold border shadow-lg transition-transform duration-200 hover:scale-[1.02] active:scale-[0.98] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        style="
          background-color: var(--accent);
          color: var(--on-accent, #0B0F17);
          border-color: var(--accent-light);
        "
      >
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" aria-hidden="true">
          <path
            d="M12 4V15M12 15L7.5 10.5M12 15L16.5 10.5M5 19H19"
            stroke="currentColor"
            stroke-width="2.2"
            stroke-linecap="round"
            stroke-linejoin="round"
          />
        </svg>
        Download APK
      </a>

      <a
        href="#demo"
        data-testid="hero-demo-cta"
        class="inline-flex items-center justify-center gap-2 min-h-[48px] px-7 py-3 rounded-full font-display text-sm sm:text-base font-bold border transition-colors duration-200 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        style="
          background-color: var(--bg-surface);
          color: var(--text-primary);
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.2));
        "
      >
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" aria-hidden="true">
          <path
            d="M8 5.5V18.5L19 12L8 5.5Z"
            stroke="currentColor"
            stroke-width="2"
            stroke-linejoin="round"
          />
        </svg>
        Explore Live Demo
      </a>
    </div>

    <!-- Quiet Architectural Metadata Line -->
    <p
      class="reveal-in mt-8 flex flex-wrap items-center justify-center gap-x-3 gap-y-1 text-xs sm:text-sm font-medium"
      style="--reveal-i: 4; color: var(--text-muted);"
    >
      <span>Zero Telemetry</span>
      <span aria-hidden="true">·</span>
      <span class="font-mono" style="color: var(--text-secondary);">Σ postings = 0</span>
      <span aria-hidden="true">·</span>
      <span>Rust + Flutter</span>
    </p>
  </div>

  <!-- Subtle Scroll Indicator Anchored Near Bottom of Full-Screen Hero -->
  <a
    href="#demo"
    aria-label="Scroll to interactive demo"
    class="reveal-in hidden sm:inline-flex items-center gap-2 absolute bottom-7 left-1/2 -translate-x-1/2 text-[11px] font-mono uppercase tracking-[0.16em] opacity-65 hover:opacity-100 transition-opacity focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
    style="--reveal-i: 5; color: var(--text-muted);"
  >
    <span>Scroll</span>
    <svg width="12" height="12" viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <path
        d="M6 9L12 15L18 9"
        stroke="currentColor"
        stroke-width="2.2"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
    </svg>
  </a>
</section>

<style>
  .hero-ambient-glow {
    background: radial-gradient(ellipse at center, var(--accent) 0%, transparent 70%);
  }
</style>
