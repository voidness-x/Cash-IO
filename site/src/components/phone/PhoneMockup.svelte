<script lang="ts">
  import { cubicOut } from 'svelte/easing';
  import { scale } from 'svelte/transition';
  import {
    DEMO_CHAPTERS,
    type DemoController,
    type DemoSnapshot,
    type PhoneTabId,
  } from '../../lib/demo/demoScript';
  import type { ThemeController } from '../../lib/theme/themeCore';
  import FloatingNavDock from './FloatingNavDock.svelte';
  import GuidedCursor from './GuidedCursor.svelte';
  import BudgetsScreen from './screens/BudgetsScreen.svelte';
  import HomeScreen from './screens/HomeScreen.svelte';
  import InsightsScreen from './screens/InsightsScreen.svelte';
  import SettingsScreen from './screens/SettingsScreen.svelte';
  import WalletsScreen from './screens/WalletsScreen.svelte';

  interface Props {
    controller: DemoController;
    theme: ThemeController;
    autoPlay?: boolean;
  }

  let { controller, theme, autoPlay = true }: Props = $props();

  let subscribedSnapshot = $state<DemoSnapshot | null>(null);
  let reducedMotion = $state<boolean>(false);

  const snapshot = $derived<DemoSnapshot>(subscribedSnapshot ?? controller.getSnapshot());
  const mode = $derived(snapshot.mode);
  const isInstant = $derived(snapshot.cursor.instant);
  const activeChapterId = $derived(snapshot.activeChapterId);

  $effect(() => {
    subscribedSnapshot = controller.getSnapshot();
    const unsubscribe = controller.subscribe((next) => {
      subscribedSnapshot = next;
    });
    return unsubscribe;
  });

  $effect(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return;
    const mql = window.matchMedia('(prefers-reduced-motion: reduce)');
    const syncMotion = (): void => {
      reducedMotion = mql.matches;
      controller.setReducedMotion(mql.matches);
    };
    syncMotion();
    mql.addEventListener('change', syncMotion);
    return () => {
      mql.removeEventListener('change', syncMotion);
    };
  });

  $effect(() => {
    if (!autoPlay || mode !== 'guided' || isInstant) {
      return;
    }

    const chapter =
      DEMO_CHAPTERS.find((item) => item.id === activeChapterId) ?? DEMO_CHAPTERS[0];
    if (!chapter || chapter.cursorPath.length <= 1) return;

    let stepIndex = 0;
    let timerId: ReturnType<typeof setTimeout> | undefined;

    const scheduleNext = (): void => {
      const currentStep = chapter.cursorPath[stepIndex % chapter.cursorPath.length];
      const delay = Math.max(400, currentStep?.delayMs ?? 800);
      timerId = setTimeout(() => {
        stepIndex = (stepIndex + 1) % chapter.cursorPath.length;
        controller.advanceCursorStep(stepIndex);
        scheduleNext();
      }, delay);
    };

    scheduleNext();

    return () => {
      if (timerId !== undefined) {
        clearTimeout(timerId);
      }
    };
  });

  function handleSelectTab(tab: PhoneTabId): void {
    controller.onUserInteract(tab);
  }

  function handleScreenPointerDown(): void {
    if (snapshot.mode === 'guided') {
      controller.onUserInteract();
    }
  }

  function handleScreenKeyDown(event: KeyboardEvent): void {
    if (snapshot.mode === 'guided' && (event.key === 'Enter' || event.key === ' ')) {
      controller.onUserInteract();
    }
  }

  function handleResumeDemo(event: MouseEvent): void {
    event.stopPropagation();
    controller.resumeGuided();
  }

  const transitionDuration = $derived(reducedMotion || snapshot.cursor.instant ? 0 : 240);
</script>

<div
  data-testid="phone-mockup"
  class="relative flex flex-col items-center w-full max-w-[356px] mx-auto"
>
  <!-- Interactive Mode Banner / Resume Demo Pill -->
  <div class="h-9 mb-2 flex items-center justify-center">
    {#if snapshot.mode === 'interactive'}
      <button
        type="button"
        data-testid="resume-demo-btn"
        onclick={handleResumeDemo}
        class="inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-full text-xs font-bold border shadow-md cursor-pointer transition-transform hover:scale-[1.02] active:scale-95 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
        style="
          background-color: var(--accent);
          color: var(--on-accent, #0B0F17);
          border-color: var(--accent-light);
        "
      >
        <svg width="12" height="12" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
          <path d="M8 5.5V18.5L19 12L8 5.5Z" />
        </svg>
        Resume demo
      </button>
    {:else}
      <span
        class="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-[11px] font-semibold border"
        style="
          background-color: var(--bg-surface);
          border-color: var(--border-hairline, rgba(178, 178, 178, 0.17));
          color: var(--text-secondary);
        "
      >
        <span class="w-1.5 h-1.5 rounded-full" style="background-color: var(--accent);"></span>
        Live guided preview · Tap anywhere to explore
      </span>
    {/if}
  </div>

  <!-- Sleek Android Phone Bezel -->
  <div
    class="relative w-full rounded-[40px] p-[10px] border shadow-2xl"
    style="
      background: linear-gradient(155deg, rgba(255, 255, 255, 0.14), rgba(15, 20, 30, 0.96) 28%, rgba(8, 10, 16, 1) 100%);
      border-color: rgba(255, 255, 255, 0.14);
      box-shadow: 0 28px 68px rgba(0, 0, 0, 0.55), 0 0 0 1px rgba(255, 255, 255, 0.06) inset;
    "
  >
    <!-- Subtle Hardware Side Buttons -->
    <span
      aria-hidden="true"
      class="hidden sm:block absolute -right-[3px] top-28 w-[3px] h-12 rounded-r-sm bg-white/15"
    ></span>
    <span
      aria-hidden="true"
      class="hidden sm:block absolute -right-[3px] top-44 w-[3px] h-8 rounded-r-sm bg-white/15"
    ></span>

    <!-- Inner Display Screen -->
    <!-- svelte-ignore a11y_no_noninteractive_element_interactions -->
    <div
      role="region"
      aria-label="Interactive Cash-IO phone screen"
      onpointerdown={handleScreenPointerDown}
      onkeydown={handleScreenKeyDown}
      class="relative w-full h-[640px] rounded-[31px] overflow-hidden flex flex-col border"
      style="
        background-color: var(--bg-primary);
        border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));
      "
    >
      <!-- Dynamic Android Status Bar + Punch-Hole Camera -->
      <header
        class="relative z-10 flex items-center justify-between px-5 pt-2.5 pb-1.5 text-[11px] font-bold select-none shrink-0"
        style="color: var(--text-primary);"
      >
        <span class="font-display tracking-tight">9:41</span>

        <!-- Camera Punch-Hole Dot -->
        <span
          aria-hidden="true"
          class="absolute left-1/2 top-2.5 -translate-x-1/2 w-3.5 h-3.5 rounded-full bg-black border border-white/15 shadow-inner"
        ></span>

        <div class="flex items-center gap-1.5" style="color: var(--text-secondary);">
          <!-- Air-gapped / Offline Shield Indicator -->
          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" aria-hidden="true">
            <path
              d="M2 2L22 22M8.5 16.5C10.4 14.8 13.6 14.8 15.5 16.5M5 13C7.1 11.1 9.6 10.2 12.1 10.2M16.5 11.2C17.4 11.6 18.2 12.2 19 13"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
            />
          </svg>
          <!-- Battery Indicator -->
          <svg width="18" height="11" viewBox="0 0 22 12" fill="none" aria-hidden="true">
            <rect
              x="1"
              y="1"
              width="17"
              height="10"
              rx="2.5"
              stroke="currentColor"
              stroke-width="1.5"
            />
            <rect x="3.5" y="3.5" width="11.5" height="5" rx="1" fill="currentColor" />
            <rect x="19.5" y="3.8" width="1.8" height="4.4" rx="0.8" fill="currentColor" />
          </svg>
        </div>
      </header>

      <!-- Active Screen Viewport with Pop-Up Scale Transition (Zero Horizontal Slide) -->
      <div class="relative flex-1 overflow-y-auto overflow-x-hidden phone-screen-scroll grid">
        {#key snapshot.activeTab}
          <div
            class="col-start-1 row-start-1 w-full min-h-full"
            in:scale={{ start: 0.955, opacity: 0, duration: transitionDuration, easing: cubicOut }}
            out:scale={{ start: 0.955, opacity: 0, duration: transitionDuration, easing: cubicOut }}
          >
            {#if snapshot.activeTab === 'home'}
              <HomeScreen />
            {:else if snapshot.activeTab === 'wallets'}
              <WalletsScreen />
            {:else if snapshot.activeTab === 'budgets'}
              <BudgetsScreen />
            {:else if snapshot.activeTab === 'insights'}
              <InsightsScreen />
            {:else}
              <SettingsScreen {theme} />
            {/if}
          </div>
        {/key}
      </div>

      <!-- Detached Frosted Floating 5-Tab Pill Dock -->
      <div class="pointer-events-none absolute inset-x-3 bottom-3 z-20">
        <div class="pointer-events-auto">
          <FloatingNavDock
            activeTab={snapshot.activeTab}
            onSelect={handleSelectTab}
            reducedMotion={reducedMotion || snapshot.cursor.instant}
          />
        </div>
      </div>

      <!-- Guided Tour Cursor -->
      <GuidedCursor
        x={snapshot.cursor.x}
        y={snapshot.cursor.y}
        tapping={snapshot.cursor.tapping}
        visible={snapshot.cursor.visible}
        instant={snapshot.cursor.instant}
      />
    </div>
  </div>
</div>

<style>
  .phone-screen-scroll {
    scrollbar-width: none;
  }

  .phone-screen-scroll::-webkit-scrollbar {
    display: none;
  }
</style>
