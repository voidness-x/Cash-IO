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

  let morph = $state(0);

  const isCompressed = $derived(morph >= 0.35);

  const navLinks = [
    { label: 'Demo', href: '#demo' },
    { label: 'Flow', href: '#flow' },
    { label: 'Stack', href: '#stack' },
    { label: 'Security', href: '#security' },
    { label: 'Download', href: '#download' },
  ] as const;

  $effect(() => {
    if (typeof window === 'undefined') return;

    const MORPH_RANGE_PX = 360;
    let rafId: number | null = null;

    const updateMorph = (): void => {
      rafId = null;
      const progress = Math.min(1, Math.max(0, window.scrollY / MORPH_RANGE_PX));
      morph = Math.round(progress * 1000) / 1000;
    };

    const onScroll = (): void => {
      if (rafId === null) {
        rafId = window.requestAnimationFrame(updateMorph);
      }
    };

    updateMorph();
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => {
      window.removeEventListener('scroll', onScroll);
      if (rafId !== null) window.cancelAnimationFrame(rafId);
    };
  });
</script>

<header
  data-testid="floating-navbar"
  data-compressed={isCompressed ? 'true' : 'false'}
  class="fixed inset-x-0 top-0 z-40 pointer-events-none"
  style="--morph: {morph};"
>
  <div
    data-testid="floating-navbar-pill"
    class="header-frame pointer-events-auto relative mx-auto"
  >
    <!-- Glass surface fades in only as the full-width bar collapses into the centered pill -->
    <div aria-hidden="true" class="header-surface"></div>

    <!-- Primary Bar: symmetric 3-column desktop grid keeps nav dead-center at all morph states -->
    <div
      class="header-row relative z-10 flex items-center justify-between md:grid md:grid-cols-[1fr_auto_1fr] gap-2 sm:gap-3"
    >
      <!-- Left: Brand Lockup -->
      <div class="flex items-center justify-start">
        <a
          href="#top"
          aria-label="Cash-IO home"
          class="inline-flex items-center gap-2 shrink-0 rounded-full py-1 px-1 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        >
          <VaultOMark size={isCompressed ? 21 : 24} />
          <CashIOLogo size="sm" showSubtitle={false} />
        </a>
      </div>

      <!-- Center: Mathematically Centered Desktop Navigation -->
      <nav
        aria-label="Primary navigation"
        class="hidden md:flex items-center justify-center gap-0.5"
      >
        {#each navLinks as link (link.href)}
          <a
            href={link.href}
            class="nav-pill-link px-3 py-1.5 rounded-full text-[13px] font-semibold transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
          >
            {link.label}
          </a>
        {/each}
      </nav>

      <!-- Right: Single Clean Theme Switcher -->
      <div class="flex items-center justify-end shrink-0">
        <ThemeSwitcher {theme} compact={isCompressed} />
      </div>
    </div>

    <!-- Compact Mobile Anchor Row (Zero Overflow) -->
    <nav
      aria-label="Mobile section navigation"
      class="relative z-10 flex md:hidden items-center justify-between gap-0.5 pt-1.5 pb-1.5 mt-0.5 border-t"
      style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));"
    >
      {#each navLinks as link (link.href)}
        <a
          href={link.href}
          class="nav-pill-link flex-1 text-center py-1 px-1 rounded-full text-[11px] font-semibold transition-colors duration-150 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        >
          {link.label}
        </a>
      {/each}
    </nav>
  </div>
</header>

<style>
  /* Continuous Enjaz-style scroll-scrubbed morph:
     --morph = 0  -> full-width transparent open header (no pill)
     --morph = 1  -> compact centered frosted glass pill */
  .header-frame {
    --pill-w: calc(100% - 1.5rem);
    --pad-rest: 1rem;
    --pad-pill: 0.85rem;

    top: calc(var(--morph) * 10px);
    width: calc(100% + (var(--pill-w) - 100%) * var(--morph));
    padding-inline: calc(var(--pad-rest) + (var(--pad-pill) - var(--pad-rest)) * var(--morph));
  }

  .header-row {
    min-height: calc(3.75rem - var(--morph) * 0.5rem);
  }

  @media (min-width: 768px) {
    .header-frame {
      --pill-w: 660px;
      --pad-rest: max(1.5rem, 50% - 576px);
      --pad-pill: 1.15rem;
      top: calc(var(--morph) * 14px);
    }

    .header-row {
      height: calc(4.25rem - var(--morph) * 1rem);
      min-height: 0;
    }
  }

  @media (min-width: 1024px) {
    .header-frame {
      --pill-w: 636px;
    }
  }

  .header-surface {
    position: absolute;
    inset: 0;
    pointer-events: none;
    border: 1px solid var(--border-hairline, rgba(178, 178, 178, 0.2));
    border-radius: calc(min(1, var(--morph) * 2) * 24px);
    opacity: clamp(0, (var(--morph) - 0.35) * 1.6, 1);
    background: color-mix(in srgb, var(--bg-surface) 78%, transparent);
    backdrop-filter: blur(20px) saturate(160%);
    -webkit-backdrop-filter: blur(20px) saturate(160%);
    box-shadow:
      inset 0 1px 0 rgba(255, 255, 255, 0.06),
      0 18px 42px -18px rgba(0, 0, 0, 0.72);
  }

  @media (min-width: 768px) {
    .header-surface {
      border-radius: calc(min(1, var(--morph) * 2) * 999px);
    }
  }

  .nav-pill-link {
    color: var(--text-secondary);
  }

  .nav-pill-link:hover,
  .nav-pill-link:focus-visible {
    color: var(--text-primary);
    background-color: var(--accent-soft, rgba(157, 141, 241, 0.14));
  }
</style>
