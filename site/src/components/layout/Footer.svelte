<script lang="ts">
  import CashIOLogo from '../brand/CashIOLogo.svelte';
  import VaultOMark from '../brand/VaultOMark.svelte';
</script>

<footer
  class="border-t py-12 px-4 sm:px-6"
  style="
    background-color: var(--bg-surface);
    border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
  "
>
  <div class="max-w-6xl mx-auto">
    <div class="flex flex-col md:flex-row md:items-center justify-between gap-8">
      <!-- Brand & Privacy Statement -->
      <div class="max-w-md">
        <div class="inline-flex items-center gap-2.5">
          <VaultOMark size={24} animate={false} />
          <CashIOLogo size="sm" showSubtitle={false} />
        </div>

        <p class="mt-3 text-sm leading-relaxed" style="color: var(--text-secondary);">
          Zero-telemetry privacy commitment: Cash-IO collects no analytics, no crash trackers, and
          no cloud telemetry. Your encrypted double-entry ledger stays exclusively on your device.
        </p>
      </div>

      <!-- External Project & Security Links -->
      <nav aria-label="Footer links" class="flex flex-wrap items-center gap-x-6 gap-y-3 text-sm">
        <a
          href="https://github.com/voidness-x/Cash-IO"
          target="_blank"
          rel="noopener noreferrer"
          class="font-semibold transition-colors underline-offset-4 hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          style="color: var(--text-primary);"
        >
          GitHub Repository
        </a>

        <a
          href="https://github.com/voidness-x/Cash-IO/blob/main/SECURITY.md"
          target="_blank"
          rel="noopener noreferrer"
          class="font-semibold transition-colors underline-offset-4 hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          style="color: var(--text-primary);"
        >
          SECURITY.md
        </a>

        <a
          href="https://github.com/voidness-x/Cash-IO/releases/latest"
          target="_blank"
          rel="noopener noreferrer"
          class="font-semibold transition-colors underline-offset-4 hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          style="color: var(--text-primary);"
        >
          Latest Releases
        </a>
      </nav>
    </div>

    <div
      class="mt-8 pt-6 border-t flex flex-col sm:flex-row sm:items-center justify-between gap-2 text-xs"
      style="
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
        color: var(--text-muted);
      "
    >
      <p class="m-0">Released under the MIT License · Open-Source Personal Finance Vault</p>
      <p class="m-0 font-mono">Built with Flutter · Rust · SQLite</p>
    </div>
  </div>
</footer>
