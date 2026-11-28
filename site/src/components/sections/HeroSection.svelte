<script lang="ts">
  import {
    FALLBACK_RELEASE_URL,
    formatBytes,
    type ReleaseInfo,
  } from '../../lib/releases/githubReleases';
  import CashIOLogo from '../brand/CashIOLogo.svelte';

  interface Props {
    release: ReleaseInfo | null;
  }

  let { release }: Props = $props();

  const hasLiveRelease = $derived(Boolean(release && !release.isFallback));
  const hasVerifiedSha256 = $derived(
    Boolean(release?.artifacts.universal?.sha256 || release?.artifacts.arm64?.sha256)
  );
  const universalArtifact = $derived(release?.artifacts.universal ?? release?.artifacts.arm64 ?? null);
  const releasePillText = $derived(
    hasLiveRelease && release
      ? hasVerifiedSha256
        ? `${release.tag} • Android APK • Verified SHA-256`
        : `${release.tag} • Android APK`
      : 'Latest Release • Android APK'
  );
  const releaseNotesHref = $derived(release?.releaseUrl ?? FALLBACK_RELEASE_URL);
  const formattedApkSize = $derived(
    universalArtifact && universalArtifact.sizeBytes > 0
      ? formatBytes(universalArtifact.sizeBytes)
      : null
  );

  const trustPills = [
    { id: 'zero-telemetry', label: 'Zero Telemetry' },
    { id: 'balanced-ledger', label: 'Σ postings = 0' },
    { id: 'rust-flutter', label: 'Rust + Flutter' },
  ] as const;
</script>

<section
  id="top"
  aria-labelledby="hero-heading"
  class="relative overflow-hidden pt-12 pb-16 sm:pt-16 sm:pb-20 lg:pt-20 lg:pb-24 px-4 sm:px-6"
>
  <!-- Ambient Radial Accent Glow synced to active --accent token -->
  <div
    aria-hidden="true"
    class="hero-ambient-glow pointer-events-none absolute left-1/2 -top-24 -translate-x-1/2 w-[680px] max-w-[140vw] h-[420px] rounded-full blur-3xl opacity-35"
  ></div>

  <div class="relative max-w-4xl mx-auto flex flex-col items-center text-center">
    <!-- Live Release Status Pill -->
    <a
      href="#download"
      data-testid="hero-release-pill"
      class="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full border text-xs sm:text-[13px] font-semibold transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
      style="
        background-color: var(--bg-surface);
        border-color: var(--border-highlight, var(--accent));
        color: var(--text-primary);
      "
    >
      <span
        aria-hidden="true"
        class="hero-status-dot w-2 h-2 rounded-full shrink-0"
        style="background-color: var(--accent);"
      ></span>
      <span>{releasePillText}</span>
    </a>

    <!-- Wordmark Eyebrow -->
    <div class="mt-6">
      <CashIOLogo size="md" showSubtitle={true} />
    </div>

    <!-- Main Headline -->
    <h1
      id="hero-heading"
      class="mt-5 font-display text-4xl sm:text-5xl lg:text-6xl font-extrabold tracking-tight leading-[1.08] max-w-3xl text-balance"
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
      An offline-first personal finance vault for Android backed by an encrypted SQLCipher
      database and a deterministic Rust double-entry ledger — built so your financial history
      never touches a server.
    </p>

    <!-- Primary & Secondary CTAs -->
    <div class="mt-8 flex flex-col sm:flex-row items-stretch sm:items-center justify-center gap-3 w-full sm:w-auto">
      <a
        href="#download"
        data-testid="hero-download-cta"
        class="inline-flex items-center justify-center gap-2 min-h-[48px] px-6 py-3 rounded-full font-display text-sm sm:text-base font-bold border shadow-lg transition-transform duration-150 hover:scale-[1.02] active:scale-[0.98] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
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
        Download Latest APK
      </a>

      <a
        href="#demo"
        data-testid="hero-demo-cta"
        class="inline-flex items-center justify-center gap-2 min-h-[48px] px-6 py-3 rounded-full font-display text-sm sm:text-base font-bold border transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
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

    <!-- Compact Artifact Metadata & External GitHub Releases Link -->
    <p class="mt-3.5 text-xs" style="color: var(--text-muted);">
      {#if formattedApkSize && universalArtifact}
        {universalArtifact.label} ({formattedApkSize}) ·
      {/if}
      <a
        href={releaseNotesHref}
        target="_blank"
        rel="noopener noreferrer"
        class="underline underline-offset-4 transition-colors hover:opacity-100 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        style="color: var(--text-secondary);"
      >
        View GitHub release notes
      </a>
    </p>

    <!-- Trust Pills -->
    <ul
      aria-label="Core architectural guarantees"
      class="mt-8 flex flex-wrap items-center justify-center gap-2.5 list-none p-0 m-0"
    >
      {#each trustPills as pill (pill.id)}
        <li
          class="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full border text-xs sm:text-[13px] font-semibold"
          style="
            background-color: var(--bg-surface);
            border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
            color: var(--text-secondary);
          "
        >
          {#if pill.id === 'zero-telemetry'}
            <svg
              width="14"
              height="14"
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
          {:else if pill.id === 'balanced-ledger'}
            <svg
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              aria-hidden="true"
              style="color: var(--accent);"
            >
              <path
                d="M5 7H19M7 12H17M9 17H15"
                stroke="currentColor"
                stroke-width="2"
                stroke-linecap="round"
              />
            </svg>
          {:else}
            <svg
              width="14"
              height="14"
              viewBox="0 0 24 24"
              fill="none"
              aria-hidden="true"
              style="color: var(--accent);"
            >
              <path
                d="M8 9L4 12L8 15M16 9L20 12L16 15M13.5 5L10.5 19"
                stroke="currentColor"
                stroke-width="2"
                stroke-linecap="round"
                stroke-linejoin="round"
              />
            </svg>
          {/if}
          <span style="color: var(--text-primary);">{pill.label}</span>
        </li>
      {/each}
    </ul>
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

  .hero-status-dot {
    box-shadow: 0 0 0 4px var(--accent-soft, rgba(157, 141, 241, 0.2));
  }

  @media (prefers-reduced-motion: no-preference) {
    .hero-status-dot {
      animation: hero-dot-pulse 2.4s ease-in-out infinite;
    }
  }

  @keyframes hero-dot-pulse {
    0%,
    100% {
      opacity: 1;
    }
    50% {
      opacity: 0.5;
    }
  }
</style>
