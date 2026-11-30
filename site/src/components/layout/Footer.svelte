<script lang="ts">
  import CashIOLogo from '../brand/CashIOLogo.svelte';
  import VaultOMark from '../brand/VaultOMark.svelte';
</script>

<footer
  class="border-t py-6 sm:py-7 px-4 sm:px-6"
  style="
    background-color: var(--bg-surface);
    border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
  "
>
  <div class="max-w-6xl mx-auto flex flex-col md:flex-row items-center justify-between gap-4">
    <!-- Compact Brand + Zero-Telemetry Statement -->
    <div class="flex flex-col sm:flex-row items-center gap-2 sm:gap-3 text-center sm:text-left">
      <div class="inline-flex items-center gap-2 shrink-0">
        <VaultOMark size={20} animate={false} />
        <CashIOLogo size="sm" showSubtitle={false} />
      </div>
      <span class="hidden sm:inline text-xs" style="color: var(--text-muted);" aria-hidden="true">
        ·
      </span>
      <p class="m-0 text-xs" style="color: var(--text-secondary);">
        Zero-telemetry privacy · MIT License · Local-only encrypted ledger
      </p>
    </div>

    <!-- Compact Links -->
    <nav aria-label="Footer links" class="flex flex-wrap items-center justify-center gap-x-5 gap-y-2 text-xs">
      <a
        href="https://github.com/voidness-x/Cash-IO"
        target="_blank"
        rel="noopener noreferrer"
        class="font-semibold transition-colors underline-offset-4 hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        style="color: var(--text-primary);"
      >
        GitHub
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
        Releases
      </a>
    </nav>
  </div>
</footer>
