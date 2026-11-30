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
  aria-labelledby="hero-heading"
  class="relative overflow-hidden pt-10 pb-14 sm:pt-14 sm:pb-18 lg:pt-16 lg:pb-20 px-4 sm:px-6"
>
  <!-- Ambient Radial Accent Glow synced to active --accent token -->
  <div
    aria-hidden="true"
    class="hero-ambient-glow pointer-events-none absolute left-1/2 -top-28 -translate-x-1/2 w-[640px] max-w-[140vw] h-[380px] rounded-full blur-3xl opacity-30"
  ></div>

  <div class="relative max-w-4xl mx-auto flex flex-col items-center text-center">
    <!-- Clean Wordmark Eyebrow (no blinking badge clutter) -->
    <CashIOLogo size="md" showSubtitle={true} />

    <!-- Main Headline -->
    <h1
      id="hero-heading"
      class="mt-6 font-display text-4xl sm:text-5xl lg:text-6xl font-extrabold tracking-tight leading-[1.08] max-w-3xl text-balance"
      style="color: var(--text-primary);"
    >
      Air-Gapped. Zero-Knowledge.
      <span style="color: var(--accent);">Double-Entry.</span>
    </h1>

    <!-- Concise Value Prop -->
    <p
      class="mt-5 text-base sm:text-lg leading-relaxed max-w-2xl"
      style="color: var(--text-secondary);"
    >
      An offline-first personal finance vault for Android backed by an encrypted SQLite ledger and
      a deterministic Rust cryptographic core — built so your financial history never touches a
      server.
    </p>

    <!-- Single Clean Action Pair -->
    <div
      class="mt-8 flex flex-col sm:flex-row items-stretch sm:items-center justify-center gap-3 w-full sm:w-auto"
    >
      <a
        href="#download"
        data-testid="hero-download-cta"
        class="inline-flex items-center justify-center gap-2 min-h-[48px] px-7 py-3 rounded-full font-display text-sm sm:text-base font-bold border shadow-lg transition-transform duration-150 hover:scale-[1.02] active:scale-[0.98] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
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
        class="inline-flex items-center justify-center gap-2 min-h-[48px] px-7 py-3 rounded-full font-display text-sm sm:text-base font-bold border transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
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

    <!-- Quiet Architectural Metadata Line (uncluttered) -->
    <p
      class="mt-6 flex flex-wrap items-center justify-center gap-x-3 gap-y-1 text-xs sm:text-sm font-medium"
      style="color: var(--text-muted);"
    >
      <span>Zero Telemetry</span>
      <span aria-hidden="true">·</span>
      <span class="font-mono" style="color: var(--text-secondary);">Σ postings = 0</span>
      <span aria-hidden="true">·</span>
      <span>Rust + Flutter</span>
    </p>
  </div>
</section>

<style>
  .hero-ambient-glow {
    background: radial-gradient(
      ellipse at center,
      var(--accent) 0%,
      transparent 70%
    );
  }
</style>
