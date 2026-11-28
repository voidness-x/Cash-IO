<script lang="ts">
  const appName = 'Cash-IO';
</script>

<main
  class="min-h-screen bg-bg-primary text-text-primary flex flex-col items-center justify-center px-6 py-16"
>
  <div
    class="max-w-xl w-full rounded-[var(--radius-lg)] bg-bg-surface border border-bg-elevated p-8 text-center shadow-2xl"
  >
    <p class="text-xs font-semibold uppercase tracking-[0.2em] text-accent-light mb-3">
      Air-Gapped · Zero-Knowledge · Double-Entry
    </p>
    <h1 class="font-display text-4xl font-bold tracking-tight text-text-primary mb-4">
      {appName}
    </h1>
    <p class="text-base text-text-secondary leading-relaxed">
      Zero-knowledge personal finance built on an encrypted, offline-first Rust double-entry ledger.
    </p>
  </div>
</main>
