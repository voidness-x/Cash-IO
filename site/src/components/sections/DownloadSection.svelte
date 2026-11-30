<script lang="ts">
  import {
    FALLBACK_RELEASE_URL,
    formatBytes,
    type ApkVariant,
    type ReleaseInfo,
  } from '../../lib/releases/githubReleases';
  import { observeRevealCards } from '../../lib/motion/revealCards';

  interface Props {
    release: ReleaseInfo | null;
    loading?: boolean;
  }

  let { release, loading = false }: Props = $props();
  let sectionContainerEl = $state<HTMLElement | null>(null);

  $effect(() => {
    if (!sectionContainerEl) return;
    return observeRevealCards(sectionContainerEl, { staggerMs: 120 });
  });

  let selectedVariant = $state<ApkVariant>('universal');
  let copiedSha = $state(false);
  let copyTimer: ReturnType<typeof setTimeout> | undefined;

  const universalArtifact = $derived(release?.artifacts.universal ?? null);
  const arm64Artifact = $derived(release?.artifacts.arm64 ?? null);
  const hasLiveArtifacts = $derived(
    Boolean(release && !release.isFallback && (universalArtifact || arm64Artifact))
  );

  const effectiveVariant = $derived<ApkVariant>(
    selectedVariant === 'arm64' && arm64Artifact
      ? 'arm64'
      : universalArtifact
        ? 'universal'
        : 'arm64'
  );

  const activeArtifact = $derived(
    hasLiveArtifacts
      ? (effectiveVariant === 'arm64' ? arm64Artifact : universalArtifact) ??
        universalArtifact ??
        arm64Artifact
      : null
  );

  const versionLabel = $derived(
    release && !release.isFallback && release.tag ? release.tag : 'Latest Release'
  );

  const formattedReleaseDate = $derived.by(() => {
    const raw = release?.publishedAt;
    if (!raw) return null;
    try {
      const parsed = new Date(raw);
      if (Number.isNaN(parsed.getTime())) return null;
      return new Intl.DateTimeFormat('en-US', {
        year: 'numeric',
        month: 'short',
        day: 'numeric',
        timeZone: 'UTC',
      }).format(parsed);
    } catch {
      return null;
    }
  });

  const formattedSize = $derived(
    activeArtifact && activeArtifact.sizeBytes > 0
      ? formatBytes(activeArtifact.sizeBytes)
      : null
  );

  const primaryDownloadHref = $derived(
    activeArtifact ? activeArtifact.downloadUrl : FALLBACK_RELEASE_URL
  );
  const secondaryReleasesHref = $derived(release?.releaseUrl ?? FALLBACK_RELEASE_URL);
  const sha256Command = $derived.by(() => {
    const artifact = activeArtifact;
    return artifact && artifact.sha256
      ? `echo '${artifact.sha256}  ${artifact.filename}' | sha256sum -c -`
      : null;
  });

  $effect(() => {
    // Reset copy feedback whenever variant or release changes
    void effectiveVariant;
    const artifact = activeArtifact;
    void (artifact ? artifact.sha256 : null);
    copiedSha = false;
  });

  $effect(() => {
    return () => {
      if (copyTimer !== undefined) {
        clearTimeout(copyTimer);
      }
    };
  });

  async function handleCopySha256(): Promise<void> {
    const artifact = activeArtifact;
    const hash = artifact ? artifact.sha256 : null;
    if (!hash || typeof navigator === 'undefined' || !navigator.clipboard?.writeText) {
      return;
    }
    try {
      await navigator.clipboard.writeText(hash);
      copiedSha = true;
      if (copyTimer !== undefined) {
        clearTimeout(copyTimer);
      }
      copyTimer = setTimeout(() => {
        copiedSha = false;
      }, 2200);
    } catch {
      copiedSha = false;
    }
  }

  const SIDELOAD_STEPS = [
    {
      step: '01',
      title: 'Download APK',
      body: 'Choose Universal APK for full device compatibility or ARM64 Slim APK for modern 64-bit Android phones.',
    },
    {
      step: '02',
      title: 'Verify SHA-256',
      body: 'Check the APK hash with sha256sum against SHA256SUMS.txt to confirm your binary matches GitHub Actions output.',
    },
    {
      step: '03',
      title: 'Allow Install Unknown Apps & Open Cash-IO',
      body: 'Tap the verified APK, allow Install Unknown Apps for your browser or file manager, and create your encrypted local vault.',
    },
  ] as const;
</script>

<section
  id="download"
  aria-labelledby="download-heading"
  class="scroll-mt-24 py-14 sm:py-20 px-4 sm:px-6 border-t"
  style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));"
>
  <div bind:this={sectionContainerEl} class="max-w-5xl mx-auto">
    <!-- Section Header -->
    <div class="text-center max-w-2xl mx-auto">
      <p
        class="text-xs font-bold uppercase tracking-[0.14em]"
        style="color: var(--accent);"
      >
        Direct Signed Android Releases
      </p>

      <h2
        id="download-heading"
        class="mt-3 font-display text-3xl sm:text-4xl lg:text-[2.5rem] font-extrabold tracking-tight leading-[1.12] text-balance"
        style="color: var(--text-primary);"
      >
        Download Cash-IO for Android.
      </h2>

      <p
        class="mt-3 text-base leading-relaxed"
        style="color: var(--text-secondary);"
      >
        Fetched directly from signed GitHub Releases with transparent SHA-256 checksums — zero
        app-store middlemen required.
      </p>
    </div>

    <!-- Primary Download Hub Card -->
    <div
      data-reveal-card
      class="mt-9 rounded-[26px] p-6 sm:p-8 lg:p-10 border shadow-2xl"
      style="
        background-color: var(--bg-surface);
        border-color: var(--border-highlight, var(--accent));
      "
    >
      <!-- Top Metadata Strip -->
      <div
        class="flex flex-wrap items-center justify-between gap-3 pb-6 border-b"
        style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));"
      >
        <div class="flex flex-wrap items-center gap-2.5">
          <span
            data-testid="download-version"
            class="inline-flex items-center gap-2 px-3.5 py-1 rounded-full font-mono text-xs sm:text-sm font-bold border"
            style="
              background-color: var(--accent-soft, rgba(157, 141, 241, 0.16));
              border-color: var(--border-highlight, var(--accent));
              color: var(--accent);
            "
          >
            {versionLabel}
          </span>

          {#if formattedReleaseDate}
            <span class="text-xs sm:text-sm font-medium" style="color: var(--text-secondary);">
              Released {formattedReleaseDate}
            </span>
          {/if}
        </div>

        <span
          class="text-xs font-mono font-semibold"
          style="color: var(--text-muted);"
        >
          Android 8.0+ · Offline SQLCipher
        </span>
      </div>

      {#if hasLiveArtifacts && activeArtifact}
        <!-- Dual-APK Architecture Variant Selector -->
        <div class="mt-6">
          <p
            class="text-xs font-bold uppercase tracking-[0.11em] mb-3"
            style="color: var(--text-muted);"
          >
            Choose Android Build Variant
          </p>

          <div
            role="group"
            aria-label="APK architecture variant"
            class="grid grid-cols-1 sm:grid-cols-2 gap-3"
          >
            <button
              type="button"
              data-testid="variant-universal-btn"
              aria-pressed={effectiveVariant === 'universal'}
              disabled={!universalArtifact}
              onclick={() => (selectedVariant = 'universal')}
              class="min-h-[64px] rounded-[16px] p-4 border text-left transition-colors duration-150 cursor-pointer disabled:opacity-45 disabled:cursor-not-allowed focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
              style="
                background-color: {effectiveVariant === 'universal' ? 'var(--bg-elevated)' : 'var(--bg-primary)'};
                border-color: {effectiveVariant === 'universal' ? 'var(--accent)' : 'var(--border-hairline, rgba(178, 178, 178, 0.17))'};
              "
            >
              <span class="flex items-center justify-between gap-2">
                <span
                  class="font-display text-sm sm:text-base font-extrabold"
                  style="color: var(--text-primary);"
                >
                  Universal APK
                </span>
                <span
                  class="px-2.5 py-0.5 rounded-full text-[11px] font-bold"
                  style="
                    background-color: {effectiveVariant === 'universal' ? 'var(--accent)' : 'var(--bg-surface)'};
                    color: {effectiveVariant === 'universal' ? 'var(--on-accent, #0B0F17)' : 'var(--text-secondary)'};
                  "
                >
                  Recommended
                </span>
              </span>
              <span class="block mt-1 text-xs" style="color: var(--text-secondary);">
                Works on all Android ARM64, ARMv7 &amp; x86_64 devices
              </span>
            </button>

            <button
              type="button"
              data-testid="variant-arm64-btn"
              aria-pressed={effectiveVariant === 'arm64'}
              disabled={!arm64Artifact}
              onclick={() => (selectedVariant = 'arm64')}
              class="min-h-[64px] rounded-[16px] p-4 border text-left transition-colors duration-150 cursor-pointer disabled:opacity-45 disabled:cursor-not-allowed focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
              style="
                background-color: {effectiveVariant === 'arm64' ? 'var(--bg-elevated)' : 'var(--bg-primary)'};
                border-color: {effectiveVariant === 'arm64' ? 'var(--accent)' : 'var(--border-hairline, rgba(178, 178, 178, 0.17))'};
              "
            >
              <span class="flex items-center justify-between gap-2">
                <span
                  class="font-display text-sm sm:text-base font-extrabold"
                  style="color: var(--text-primary);"
                >
                  ARM64 Slim APK
                </span>
                <span
                  class="px-2.5 py-0.5 rounded-full text-[11px] font-bold"
                  style="
                    background-color: {effectiveVariant === 'arm64' ? 'var(--accent)' : 'var(--bg-surface)'};
                    color: {effectiveVariant === 'arm64' ? 'var(--on-accent, #0B0F17)' : 'var(--text-secondary)'};
                  "
                >
                  64-bit • Smaller
                </span>
              </span>
              <span class="block mt-1 text-xs" style="color: var(--text-secondary);">
                Optimized footprint for modern 64-bit Android phones
              </span>
            </button>
          </div>
        </div>

        <!-- Live Artifact Metadata + Primary Download Action -->
        <div
          class="mt-6 rounded-[18px] p-5 border flex flex-col sm:flex-row sm:items-center justify-between gap-5"
          style="
            background-color: var(--bg-primary);
            border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
          "
        >
          <div class="min-w-0">
            <p
              class="font-mono text-xs sm:text-sm font-bold break-all"
              style="color: var(--text-primary);"
            >
              {activeArtifact.filename}
            </p>
            <div class="mt-1.5 flex flex-wrap items-center gap-3 text-xs sm:text-sm">
              {#if formattedSize}
                <span
                  data-testid="download-size"
                  class="font-mono font-semibold"
                  style="color: var(--accent);"
                >
                  {formattedSize}
                </span>
                <span style="color: var(--text-muted);">·</span>
              {/if}
              <span style="color: var(--text-secondary);">
                {activeArtifact.label} ({activeArtifact.badge})
              </span>
            </div>
          </div>

          <a
            href={primaryDownloadHref}
            rel="noopener noreferrer"
            data-testid="download-apk-btn"
            class="inline-flex items-center justify-center gap-2 shrink-0 min-h-[48px] px-6 py-3 rounded-full font-display text-sm sm:text-base font-bold border shadow-lg transition-transform duration-150 hover:scale-[1.02] active:scale-[0.98] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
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
            Download {activeArtifact.label}
          </a>
        </div>

        <!-- SHA-256 Verification Block -->
        {#if activeArtifact.sha256 || release?.checksumsUrl}
          <div
            class="mt-5 rounded-[18px] p-5 border"
            style="
              background-color: var(--bg-primary);
              border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
            "
          >
            <div class="flex flex-wrap items-center justify-between gap-2">
              <span
                class="text-xs font-bold uppercase tracking-[0.11em]"
                style="color: var(--text-muted);"
              >
                SHA-256 Artifact Verification
              </span>

              {#if release?.checksumsUrl}
                <a
                  href={release.checksumsUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  data-testid="checksums-link"
                  class="text-xs font-mono font-bold underline underline-offset-4 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
                  style="color: var(--accent);"
                >
                  SHA256SUMS.txt
                </a>
              {/if}
            </div>

            {#if activeArtifact.sha256}
              <div
                class="mt-3 flex flex-col sm:flex-row sm:items-center justify-between gap-3 rounded-[12px] p-3 border"
                style="
                  background-color: var(--bg-surface);
                  border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
                "
              >
                <code
                  data-testid="download-sha256"
                  class="font-mono text-xs break-all select-all"
                  style="color: var(--text-primary);"
                >
                  {activeArtifact.sha256}
                </code>

                <button
                  type="button"
                  data-testid="copy-sha256-btn"
                  onclick={handleCopySha256}
                  aria-label="Copy SHA-256 checksum"
                  class="inline-flex items-center justify-center gap-1.5 shrink-0 min-h-[36px] px-3.5 py-1.5 rounded-full border text-xs font-bold font-display cursor-pointer transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
                  style="
                    background-color: {copiedSha ? 'var(--accent)' : 'var(--bg-elevated)'};
                    color: {copiedSha ? 'var(--on-accent, #0B0F17)' : 'var(--text-primary)'};
                    border-color: {copiedSha ? 'var(--accent-light)' : 'var(--border-hairline, rgba(178, 178, 178, 0.17))'};
                  "
                >
                  {copiedSha ? 'Copied' : 'Copy'}
                </button>
              </div>

              {#if sha256Command}
                <div class="mt-3">
                  <p class="text-[11px] font-semibold mb-1.5" style="color: var(--text-muted);">
                    Verify locally with sha256sum:
                  </p>
                  <pre
                    class="rounded-[12px] p-3 border overflow-x-auto text-[11px] font-mono m-0"
                    style="
                      background-color: var(--bg-surface);
                      border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
                      color: var(--text-secondary);
                    "
                  ><code>{sha256Command}</code></pre>
                </div>
              {/if}
            {/if}
          </div>
        {/if}
      {:else}
        <!-- Graceful Fallback State (GitHub API rate limit / offline / loading) -->
        <div
          class="mt-6 rounded-[18px] p-6 border flex flex-col sm:flex-row sm:items-center justify-between gap-5"
          style="
            background-color: var(--bg-primary);
            border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
          "
        >
          <div class="max-w-xl">
            <h3
              class="font-display text-lg font-extrabold tracking-tight"
              style="color: var(--text-primary);"
            >
              {loading && !release
                ? 'Fetching signed release metadata…'
                : 'Download directly from GitHub Releases'}
            </h3>
            <p class="mt-1.5 text-sm leading-relaxed" style="color: var(--text-secondary);">
              {loading && !release
                ? 'Or open the official GitHub Releases page directly to download the latest Universal or ARM64 Android APK and SHA256SUMS.txt.'
                : 'Live GitHub release metadata is temporarily unavailable. Download the latest Universal or ARM64 Android APK and SHA256SUMS.txt directly from our official GitHub Releases page.'}
            </p>
          </div>

          <a
            href={FALLBACK_RELEASE_URL}
            target="_blank"
            rel="noopener noreferrer"
            data-testid="download-apk-btn"
            class="inline-flex items-center justify-center gap-2 shrink-0 min-h-[48px] px-6 py-3 rounded-full font-display text-sm sm:text-base font-bold border shadow-lg transition-transform duration-150 hover:scale-[1.02] active:scale-[0.98] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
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
            Download on GitHub Releases
          </a>
        </div>
      {/if}

      <!-- Secondary Platform Link -->
      <div class="mt-5 flex flex-wrap items-center justify-between gap-3 text-xs sm:text-sm">
        <span style="color: var(--text-muted);">
          Signed by CI · Reproducible SHA-256 digests
        </span>
        <a
          href={secondaryReleasesHref}
          target="_blank"
          rel="noopener noreferrer"
          class="font-semibold underline underline-offset-4 transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          style="color: var(--text-secondary);"
        >
          All releases &amp; platforms (iOS IPA / Web)
        </a>
      </div>
    </div>

    <!-- 3-Step Android Sideload Guide -->
    <div class="mt-8">
      <h3
        class="font-display text-sm font-bold uppercase tracking-[0.12em] text-center"
        style="color: var(--text-muted);"
      >
        3-Step Android Sideload Guide
      </h3>

      <ol class="mt-4 grid grid-cols-1 md:grid-cols-3 gap-4 list-none p-0 m-0">
        {#each SIDELOAD_STEPS as item (item.step)}
          <li
            data-reveal-card
            class="rounded-[18px] p-5 border"
            style="
              background-color: var(--bg-surface);
              border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
            "
          >
            <span
              class="inline-flex items-center justify-center w-8 h-8 rounded-full font-mono text-xs font-bold border"
              style="
                background-color: var(--accent-soft, rgba(157, 141, 241, 0.16));
                border-color: var(--border-highlight, var(--accent));
                color: var(--accent);
              "
            >
              {item.step}
            </span>
            <h4
              class="mt-3 font-display text-base font-extrabold tracking-tight"
              style="color: var(--text-primary);"
            >
              {item.title}
            </h4>
            <p class="mt-1.5 text-sm leading-relaxed" style="color: var(--text-secondary);">
              {item.body}
            </p>
          </li>
        {/each}
      </ol>
    </div>
  </div>
</section>
