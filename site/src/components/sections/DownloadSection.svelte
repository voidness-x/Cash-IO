<script lang="ts">
  import { observeRevealCards } from '../../lib/motion/revealCards';
  import {
    FALLBACK_RELEASE_URL,
    formatBytes,
    type ApkVariant,
    type ReleaseInfo,
  } from '../../lib/releases/githubReleases';

  interface Props {
    release: ReleaseInfo | null;
    loading?: boolean;
  }

  let { release, loading = false }: Props = $props();

  let sectionContainerEl = $state<HTMLElement | null>(null);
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
    activeArtifact && activeArtifact.sizeBytes > 0 ? formatBytes(activeArtifact.sizeBytes) : null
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
    if (!sectionContainerEl) return;
    return observeRevealCards(sectionContainerEl, { staggerMs: 140 });
  });

  $effect(() => {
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
</script>

<section
  id="download"
  data-snap-section
  aria-labelledby="download-heading"
  class="scroll-mt-20 min-h-[100svh] flex flex-col justify-center py-20 sm:py-24 px-4 sm:px-6 border-t"
  style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));"
>
  <div bind:this={sectionContainerEl} class="max-w-3xl mx-auto w-full text-center">
    <!-- Minimal Section Header -->
    <div data-reveal-card>
      <p class="text-xs font-bold uppercase tracking-[0.14em]" style="color: var(--accent);">
        Android Release
      </p>

      <h2
        id="download-heading"
        class="mt-3 font-display text-3xl sm:text-4xl lg:text-[2.75rem] font-extrabold tracking-tight leading-[1.1] text-balance"
        style="color: var(--text-primary);"
      >
        Download Cash-IO.
      </h2>

      <p class="mt-3.5 text-base leading-relaxed max-w-xl mx-auto" style="color: var(--text-secondary);">
        Signed directly by GitHub Actions with verifiable SHA-256 checksums — no app store
        intermediaries.
      </p>
    </div>

    <!-- Single Clean Download Surface -->
    <div
      data-reveal-card
      class="mt-10 rounded-[26px] p-6 sm:p-9 border text-center"
      style="
        background-color: var(--bg-surface);
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.18));
      "
    >
      <!-- Quiet Version + Date Line -->
      <div class="flex flex-wrap items-center justify-center gap-2.5 text-xs">
        <span
          data-testid="download-version"
          class="px-3 py-1 rounded-full font-mono font-bold border"
          style="
            background-color: var(--accent-soft, rgba(157, 141, 241, 0.14));
            border-color: var(--border-highlight, var(--accent));
            color: var(--accent);
          "
        >
          {versionLabel}
        </span>

        {#if formattedReleaseDate}
          <span style="color: var(--text-muted);">·</span>
          <span style="color: var(--text-secondary);">{formattedReleaseDate}</span>
        {/if}

        <span style="color: var(--text-muted);">·</span>
        <span style="color: var(--text-muted);">Android 8.0+</span>
      </div>

      {#if hasLiveArtifacts && activeArtifact}
        <!-- Sleek Compact Segmented Variant Toggle -->
        <div class="mt-7 flex justify-center">
          <div
            role="group"
            aria-label="APK architecture variant"
            class="inline-flex items-center p-1 rounded-full border gap-1"
            style="
              background-color: var(--bg-primary);
              border-color: var(--border-hairline, rgba(178, 178, 178, 0.18));
            "
          >
            <button
              type="button"
              data-testid="variant-universal-btn"
              aria-pressed={effectiveVariant === 'universal'}
              disabled={!universalArtifact}
              onclick={() => (selectedVariant = 'universal')}
              class="min-h-[38px] px-4 py-1.5 rounded-full font-display text-xs sm:text-sm font-bold cursor-pointer transition-colors duration-150 disabled:opacity-45 disabled:cursor-not-allowed focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
              style="
                background-color: {effectiveVariant === 'universal'
                  ? 'var(--accent)'
                  : 'transparent'};
                color: {effectiveVariant === 'universal'
                  ? 'var(--on-accent, #0B0F17)'
                  : 'var(--text-secondary)'};
              "
            >
              Universal APK
            </button>

            <button
              type="button"
              data-testid="variant-arm64-btn"
              aria-pressed={effectiveVariant === 'arm64'}
              disabled={!arm64Artifact}
              onclick={() => (selectedVariant = 'arm64')}
              class="min-h-[38px] px-4 py-1.5 rounded-full font-display text-xs sm:text-sm font-bold cursor-pointer transition-colors duration-150 disabled:opacity-45 disabled:cursor-not-allowed focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
              style="
                background-color: {effectiveVariant === 'arm64' ? 'var(--accent)' : 'transparent'};
                color: {effectiveVariant === 'arm64'
                  ? 'var(--on-accent, #0B0F17)'
                  : 'var(--text-secondary)'};
              "
            >
              ARM64 Slim
            </button>
          </div>
        </div>

        <!-- Single Prominent Primary Download Action -->
        <div class="mt-7 flex flex-col items-center">
          <a
            href={primaryDownloadHref}
            rel="noopener noreferrer"
            data-testid="download-apk-btn"
            class="inline-flex items-center justify-center gap-2.5 min-h-[52px] px-8 py-3 rounded-full font-display text-sm sm:text-base font-bold border shadow-xl transition-transform duration-200 hover:scale-[1.02] active:scale-[0.98] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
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

          <p class="mt-3.5 flex flex-wrap items-center justify-center gap-2 text-xs font-mono">
            <span style="color: var(--text-secondary);">{activeArtifact.filename}</span>
            {#if formattedSize}
              <span style="color: var(--text-muted);">·</span>
              <span data-testid="download-size" style="color: var(--accent); font-weight: 700;">
                {formattedSize}
              </span>
            {/if}
          </p>
        </div>

        <!-- Clean Inline SHA-256 Strip -->
        {#if activeArtifact.sha256 || release?.checksumsUrl}
          <div
            class="mt-7 pt-6 border-t text-left"
            style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));"
          >
            <div class="flex flex-wrap items-center justify-between gap-2 mb-2.5">
              <span
                class="text-[11px] font-bold uppercase tracking-[0.12em]"
                style="color: var(--text-muted);"
              >
                SHA-256 Checksum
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
                class="flex items-center justify-between gap-3 rounded-[14px] px-3.5 py-2.5 border"
                style="
                  background-color: var(--bg-primary);
                  border-color: var(--border-hairline, rgba(178, 178, 178, 0.16));
                "
              >
                <code
                  data-testid="download-sha256"
                  class="font-mono text-[11px] sm:text-xs truncate select-all"
                  style="color: var(--text-secondary);"
                >
                  {activeArtifact.sha256}
                </code>

                <button
                  type="button"
                  data-testid="copy-sha256-btn"
                  onclick={handleCopySha256}
                  aria-label="Copy SHA-256 checksum"
                  class="shrink-0 min-h-[32px] px-3 py-1 rounded-full border text-xs font-bold font-display cursor-pointer transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
                  style="
                    background-color: {copiedSha ? 'var(--accent)' : 'var(--bg-surface)'};
                    color: {copiedSha ? 'var(--on-accent, #0B0F17)' : 'var(--text-primary)'};
                    border-color: {copiedSha
                      ? 'var(--accent-light)'
                      : 'var(--border-hairline, rgba(178, 178, 178, 0.17))'};
                  "
                >
                  {copiedSha ? 'Copied' : 'Copy'}
                </button>
              </div>
            {/if}
          </div>
        {/if}
      {:else}
        <!-- Clean Graceful Fallback -->
        <div class="mt-7 flex flex-col items-center">
          <p class="text-sm max-w-md" style="color: var(--text-secondary);">
            {loading && !release
              ? 'Loading latest release metadata…'
              : 'Open the official GitHub Releases page to download the latest Universal or ARM64 APK and SHA256SUMS.txt.'}
          </p>

          <a
            href={FALLBACK_RELEASE_URL}
            target="_blank"
            rel="noopener noreferrer"
            data-testid="download-apk-btn"
            class="mt-5 inline-flex items-center justify-center gap-2 min-h-[50px] px-7 py-3 rounded-full font-display text-sm sm:text-base font-bold border shadow-lg transition-transform duration-200 hover:scale-[1.02] active:scale-[0.98] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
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

      <!-- Progressive Disclosure: Optional Terminal Verification & Sideload Guide -->
      <div
        class="mt-6 pt-5 border-t flex flex-col sm:flex-row items-center justify-between gap-3 text-xs"
        style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));"
      >
        <details class="w-full sm:w-auto text-left">
          <summary
            class="cursor-pointer font-semibold select-none list-none inline-flex items-center gap-1.5"
            style="color: var(--text-secondary);"
          >
            <span>Install &amp; verify instructions</span>
            <span aria-hidden="true" style="color: var(--accent);">▾</span>
          </summary>

          <div
            class="mt-4 rounded-[16px] p-4 border space-y-3 text-xs"
            style="
              background-color: var(--bg-primary);
              border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
              color: var(--text-secondary);
            "
          >
            <ol class="space-y-1.5 pl-4 m-0 list-decimal">
              <li>Download Universal APK (all devices) or ARM64 Slim (modern 64-bit phones).</li>
              <li>Verify the checksum against <code class="font-mono">SHA256SUMS.txt</code>.</li>
              <li>Tap the APK, allow Install Unknown Apps, and initialize your local vault.</li>
            </ol>

            {#if sha256Command}
              <pre
                class="rounded-[10px] p-2.5 border overflow-x-auto text-[11px] font-mono m-0"
                style="
                  background-color: var(--bg-surface);
                  border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
                  color: var(--text-secondary);
                "
              ><code>{sha256Command}</code></pre>
            {/if}
          </div>
        </details>

        <a
          href={secondaryReleasesHref}
          target="_blank"
          rel="noopener noreferrer"
          class="font-semibold underline underline-offset-4 shrink-0 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          style="color: var(--text-secondary);"
        >
          All releases &amp; platforms
        </a>
      </div>
    </div>
  </div>
</section>
