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

  let { theme, release: _release }: Props = $props();

  let isScrolled = $state(false);

  const navLinks = [
    { label: 'Demo', href: '#demo' },
    { label: 'Stack', href: '#stack' },
    { label: 'Security', href: '#security' },
    { label: 'Download', href: '#download' },
  ] as const;

  $effect(() => {
    if (typeof window === 'undefined') return;

    const handleScroll = (): void => {
      isScrolled = window.scrollY > 32;
    };

    handleScroll();
    window.addEventListener('scroll', handleScroll, { passive: true });
    return () => {
      window.removeEventListener('scroll', handleScroll);
    };
  });
</script>

<header
  data-testid="floating-navbar"
  data-compressed={isScrolled ? 'true' : 'false'}
  class="sticky top-0 z-40 w-full pointer-events-none px-4 sm:px-6 transition-[padding] duration-300 ease-out {isScrolled
    ? 'pt-2.5 pb-1'
    : 'pt-4 pb-2'}"
>
  <div
    data-testid="floating-navbar-pill"
    class="pointer-events-auto mx-auto border backdrop-blur-xl transition-[max-width,padding,box-shadow,border-color] duration-300 ease-out rounded-[24px] md:rounded-full {isScrolled
      ? 'max-w-3xl px-4 py-1.5 shadow-2xl'
      : 'max-w-5xl px-5 py-2.5 shadow-lg'}"
    style="
      background-color: var(--bg-glass, rgba(22, 29, 43, 0.86));
      border-color: {isScrolled
        ? 'var(--border-highlight, var(--accent))'
        : 'var(--border-hairline, rgba(178, 178, 178, 0.18))'};
    "
  >
    <!-- Primary Bar: symmetric 3-column grid on desktop so nav links stay dead-center -->
    <div
      class="flex items-center justify-between md:grid md:grid-cols-[1fr_auto_1fr] gap-3 transition-[min-height] duration-300 {isScrolled
        ? 'min-h-[44px]'
        : 'min-h-[50px]'}"
    >
      <!-- Left: Brand Lockup -->
      <div class="flex items-center justify-start">
        <a
          href="#top"
          aria-label="Cash-IO home"
          class="inline-flex items-center gap-2.5 shrink-0 rounded-full py-1 px-1.5 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        >
          <VaultOMark size={isScrolled ? 22 : 25} />
          <CashIOLogo size="sm" showSubtitle={false} />
        </a>
      </div>

      <!-- Center: Mathematically Centered Desktop Navigation -->
      <nav
        aria-label="Primary navigation"
        class="hidden md:flex items-center justify-center gap-1"
      >
        {#each navLinks as link (link.href)}
          <a
            href={link.href}
            class="nav-pill-link px-3.5 py-1.5 rounded-full text-sm font-semibold transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          >
            {link.label}
          </a>
        {/each}
      </nav>

      <!-- Right: Theme Switcher (clean single control, zero redundant download clutter) -->
      <div class="flex items-center justify-end shrink-0">
        <ThemeSwitcher {theme} compact={isScrolled} />
      </div>
    </div>

    <!-- Compact Mobile Horizontal Anchor Bar (Zero Overflow) -->
    <nav
      aria-label="Mobile section navigation"
      class="flex md:hidden items-center justify-between gap-1 mt-1.5 pt-1.5 border-t"
      style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));"
    >
      {#each navLinks as link (link.href)}
        <a
          href={link.href}
          class="nav-pill-link flex-1 text-center py-1 px-2 rounded-full text-xs font-semibold transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        >
          {link.label}
        </a>
      {/each}
    </nav>
  </div>
</header>

<style>
  .nav-pill-link {
    color: var(--text-secondary);
  }

  .nav-pill-link:hover,
  .nav-pill-link:focus-visible {
    color: var(--text-primary);
    background-color: var(--accent-soft, rgba(157, 141, 241, 0.14));
  }
</style>
