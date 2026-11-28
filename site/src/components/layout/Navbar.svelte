<script lang="ts">
  import type { ReleaseInfo } from '../../lib/releases/githubReleases';
  import type { ThemeController } from '../../lib/theme/themeCore';
  import CashIOLogo from '../brand/CashIOLogo.svelte';
  import VaultOMark from '../brand/VaultOMark.svelte';
  import ThemeSwitcher from './ThemeSwitcher.svelte';

  interface Props {
    theme: ThemeController;
    release: ReleaseInfo | null;
  }

  let { theme, release }: Props = $props();

  const navLinks = [
    { label: 'Demo', href: '#demo' },
    { label: 'Stack', href: '#stack' },
    { label: 'Security', href: '#security' },
    { label: 'Download', href: '#download' },
  ] as const;

  const liveTag = $derived(release && !release.isFallback ? release.tag : null);
</script>

<header
  class="sticky top-0 z-40 w-full border-b transition-colors duration-200"
  style="
    background-color: var(--bg-glass, rgba(22, 29, 43, 0.88));
    backdrop-filter: blur(16px);
    -webkit-backdrop-filter: blur(16px);
    border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
  "
>
  <div class="max-w-6xl mx-auto px-4 sm:px-6">
    <!-- Primary Bar -->
    <div class="h-16 flex items-center justify-between gap-2 sm:gap-4">
      <!-- Brand Lockup -->
      <a
        href="#top"
        aria-label="Cash-IO home"
        class="inline-flex items-center gap-2.5 shrink-0 rounded-lg py-1 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
      >
        <VaultOMark size={26} />
        <CashIOLogo size="sm" showSubtitle={false} />
      </a>

      <!-- Desktop Anchor Navigation -->
      <nav aria-label="Primary navigation" class="hidden md:flex items-center gap-1">
        {#each navLinks as link (link.href)}
          <a
            href={link.href}
            class="px-3.5 py-2 rounded-full text-sm font-semibold transition-colors duration-150 hover:opacity-100 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
            style="color: var(--text-secondary);"
          >
            {link.label}
          </a>
        {/each}
      </nav>

      <!-- Right Controls: Theme Switcher + Compact Download APK CTA -->
      <div class="flex items-center gap-2 shrink-0">
        <ThemeSwitcher {theme} />

        <a
          href="#download"
          class="inline-flex items-center gap-1.5 min-h-[40px] px-3 sm:px-4 py-1.5 rounded-full text-xs sm:text-sm font-bold font-display tracking-tight border shadow-sm transition-transform duration-150 hover:scale-[1.02] active:scale-[0.98] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          style="
            background-color: var(--accent);
            color: var(--on-accent, #0B0F17);
            border-color: var(--accent-light);
          "
        >
          <svg
            width="14"
            height="14"
            viewBox="0 0 24 24"
            fill="none"
            aria-hidden="true"
            class="shrink-0"
          >
            <path
              d="M12 4V15M12 15L7.5 10.5M12 15L16.5 10.5M5 19H19"
              stroke="currentColor"
              stroke-width="2.2"
              stroke-linecap="round"
              stroke-linejoin="round"
            />
          </svg>
          <span>Download APK</span>
          {#if liveTag}
            <span class="hidden lg:inline opacity-80 text-[11px] font-semibold">
              {liveTag}
            </span>
          {/if}
        </a>
      </div>
    </div>

    <!-- Compact Mobile Horizontal Anchor Bar (Zero Overflow) -->
    <nav
      aria-label="Mobile section navigation"
      class="flex md:hidden items-center justify-between gap-1 py-1.5 border-t"
      style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));"
    >
      {#each navLinks as link (link.href)}
        <a
          href={link.href}
          class="flex-1 text-center py-1.5 px-2 rounded-full text-xs font-semibold transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          style="color: var(--text-secondary);"
        >
          {link.label}
        </a>
      {/each}
    </nav>
  </div>
</header>
