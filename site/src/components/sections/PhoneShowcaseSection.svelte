<script lang="ts">
  import {
    DEMO_CHAPTERS,
    type DemoController,
    type DemoSnapshot,
    type PhoneTabId,
  } from '../../lib/demo/demoScript';
  import { loadGsapScrollTrigger } from '../../lib/motion/loadScrollTrigger';
  import type { ThemeController } from '../../lib/theme/themeCore';
  import PhoneMockup from '../phone/PhoneMockup.svelte';

  interface Props {
    controller: DemoController;
    theme: ThemeController;
  }

  let { controller, theme }: Props = $props();

  let subscribedSnapshot = $state<DemoSnapshot | null>(null);
  let chapterListEl = $state<HTMLElement | null>(null);
  let suppressScrollUntil = 0;

  const snapshot = $derived<DemoSnapshot>(subscribedSnapshot ?? controller.getSnapshot());
  const activeTab = $derived(snapshot.activeTab);
  const activeChapter = $derived(
    DEMO_CHAPTERS.find((chapter) => chapter.id === activeTab) ?? DEMO_CHAPTERS[0]
  );

  $effect(() => {
    subscribedSnapshot = controller.getSnapshot();
    const unsubscribe = controller.subscribe((next) => {
      subscribedSnapshot = next;
    });
    return unsubscribe;
  });

  $effect(() => {
    if (typeof window === 'undefined' || !chapterListEl) return;

    const cards = Array.from(
      chapterListEl.querySelectorAll<HTMLElement>('[data-chapter-id]')
    );
    if (cards.length === 0) return;

    let cancelled = false;
    let ready = false;
    let readyRafId: number | undefined;
    let mm: { revert: () => void } | undefined;

    void loadGsapScrollTrigger()
      .then(({ gsap, ScrollTrigger }) => {
        if (cancelled) return;

        const matchMedia = gsap.matchMedia();
        mm = matchMedia;

        const syncChapterFromScroll = (chapterId: PhoneTabId): void => {
          if (!ready || performance.now() < suppressScrollUntil) return;
          controller.setChapter(chapterId);
        };

        matchMedia.add('(min-width: 1024px)', () => {
          for (const card of cards) {
            const chapterId = card.dataset.chapterId as PhoneTabId | undefined;
            if (!chapterId) continue;

            ScrollTrigger.create({
              trigger: card,
              start: 'top 35%',
              end: 'bottom 35%',
              onEnter: () => syncChapterFromScroll(chapterId),
              onEnterBack: () => syncChapterFromScroll(chapterId),
            });
          }
        });

        matchMedia.add('(min-width: 1024px) and (prefers-reduced-motion: no-preference)', () => {
          for (const card of cards) {
            gsap.fromTo(
              card,
              { y: 16 },
              {
                y: 0,
                duration: 0.45,
                ease: 'power2.out',
                scrollTrigger: {
                  trigger: card,
                  start: 'top 88%',
                  once: true,
                },
              }
            );
          }
        });

        readyRafId = window.requestAnimationFrame(() => {
          if (!cancelled) {
            ready = true;
          }
        });
      })
      .catch(() => {});

    return () => {
      cancelled = true;
      if (readyRafId !== undefined) {
        window.cancelAnimationFrame(readyRafId);
      }
      mm?.revert();
    };
  });

  function handleChapterSelect(chapterId: PhoneTabId): void {
    suppressScrollUntil = performance.now() + 250;
    const current = controller.getSnapshot();
    controller.setChapter(chapterId);
    if (current.mode === 'interactive') {
      controller.onUserInteract(chapterId);
    }
  }
</script>

<section
  id="demo"
  aria-labelledby="demo-heading"
  class="scroll-mt-24 py-14 sm:py-20 lg:py-28 px-4 sm:px-6"
>
  <div class="max-w-6xl mx-auto">
    <!-- Section Header -->
    <div class="max-w-2xl mx-auto lg:mx-0 text-center lg:text-left">
      <p
        class="inline-flex items-center gap-2 px-3 py-1 rounded-full border text-xs font-bold uppercase tracking-[0.12em]"
        style="
          background-color: var(--bg-surface);
          border-color: var(--border-highlight, var(--accent));
          color: var(--accent);
        "
      >
        <span class="w-1.5 h-1.5 rounded-full" style="background-color: var(--accent);"></span>
        Interactive App Tour
      </p>

      <h2
        id="demo-heading"
        class="mt-4 font-display text-3xl sm:text-4xl lg:text-[2.65rem] font-extrabold tracking-tight leading-[1.12] text-balance"
        style="color: var(--text-primary);"
      >
        Scroll through every screen — or tap directly inside.
      </h2>

      <p
        class="mt-3.5 text-base sm:text-lg leading-relaxed"
        style="color: var(--text-secondary);"
      >
        Watch the guided ledger tour respond as you scroll, or take control of the phone at any
        moment to test wallets, locked goals, and all 8 theme presets live.
      </p>
    </div>

    <!-- Desktop: Two-Column Scrollable Chapters + Sticky Phone | Mobile: Phone Above Chapter Pills -->
    <div class="mt-10 lg:mt-14 grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-12 items-start">
      <!-- Single PhoneMockup Instance (Top on Mobile, Pinned Right on Desktop) -->
      <div class="order-1 lg:order-2 lg:col-span-5 lg:sticky lg:top-24 flex flex-col items-center">
        <PhoneMockup {controller} {theme} />
      </div>

      <!-- Chapters Column (Bottom on Mobile, Scrollable Left on Desktop) -->
      <div class="order-2 lg:order-1 lg:col-span-7">
        <!-- Mobile (< 1024px): Horizontal Chapter Pill Selectors + Active Chapter Summary -->
        <div class="lg:hidden">
          <div
            role="group"
            aria-label="Interactive tour chapters"
            class="flex flex-wrap items-center justify-center gap-2"
          >
            {#each DEMO_CHAPTERS as chapter (chapter.id)}
              {@const isSelected = activeTab === chapter.id}
              <button
                type="button"
                data-testid="chapter-pill-{chapter.id}"
                aria-pressed={isSelected}
                onclick={() => handleChapterSelect(chapter.id)}
                class="min-h-[40px] px-3.5 py-2 rounded-full border text-xs font-bold font-display tracking-tight transition-colors duration-150 cursor-pointer focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)]"
                style="
                  background-color: {isSelected ? 'var(--accent)' : 'var(--bg-surface)'};
                  color: {isSelected ? 'var(--on-accent, #0B0F17)' : 'var(--text-primary)'};
                  border-color: {isSelected ? 'var(--accent-light)' : 'var(--border-hairline, rgba(178, 178, 178, 0.17))'};
                "
              >
                {chapter.badge.split('·')[0].trim()} · {chapter.id.charAt(0).toUpperCase() + chapter.id.slice(1)}
              </button>
            {/each}
          </div>

          <article
            class="mt-5 rounded-[22px] p-6 border"
            style="
              background-color: var(--bg-surface);
              border-color: var(--border-highlight, var(--accent));
            "
          >
            <p
              class="text-xs font-bold uppercase tracking-[0.12em]"
              style="color: var(--accent);"
            >
              {activeChapter.badge}
            </p>
            <h3
              class="mt-2 font-display text-xl font-extrabold tracking-tight"
              style="color: var(--text-primary);"
            >
              {activeChapter.title}
            </h3>
            <p class="mt-1 text-sm font-semibold" style="color: var(--accent);">
              {activeChapter.subtitle}
            </p>
            <p class="mt-2.5 text-sm leading-relaxed" style="color: var(--text-secondary);">
              {activeChapter.description}
            </p>
            <ul class="mt-4 space-y-2 list-none p-0 m-0">
              {#each activeChapter.highlights as item (item)}
                <li class="flex items-start gap-2.5 text-sm" style="color: var(--text-primary);">
                  <svg
                    width="16"
                    height="16"
                    viewBox="0 0 24 24"
                    fill="none"
                    aria-hidden="true"
                    class="shrink-0 mt-0.5"
                    style="color: var(--accent);"
                  >
                    <path
                      d="M5 13L9.5 17.5L19 7.5"
                      stroke="currentColor"
                      stroke-width="2.4"
                      stroke-linecap="round"
                      stroke-linejoin="round"
                    />
                  </svg>
                  <span>{item}</span>
                </li>
              {/each}
            </ul>
          </article>
        </div>

        <!-- Desktop (>= 1024px): All 5 Scroll-Synced Clickable Chapter Cards -->
        <div
          bind:this={chapterListEl}
          class="hidden lg:flex lg:flex-col lg:gap-14 lg:pb-56"
          aria-label="Scrollable feature chapters"
        >
          {#each DEMO_CHAPTERS as chapter, idx (chapter.id)}
            {@const isSelected = activeTab === chapter.id}
            <article
              data-chapter-id={chapter.id}
              data-testid="chapter-card-{chapter.id}"
              class="chapter-card relative text-left w-full min-h-[480px] rounded-[24px] p-8 border transition-colors duration-200 flex flex-col justify-between focus-within:ring-2 focus-within:ring-[var(--accent)]"
              style="
                background-color: {isSelected ? 'var(--bg-elevated)' : 'var(--bg-surface)'};
                border-color: {isSelected ? 'var(--border-highlight, var(--accent))' : 'var(--border-hairline, rgba(178, 178, 178, 0.17))'};
              "
            >
              <div>
                <div class="flex items-center justify-between gap-3">
                  <span
                    class="text-xs font-bold uppercase tracking-[0.12em]"
                    style="color: {isSelected ? 'var(--accent)' : 'var(--text-muted)'};"
                  >
                    {chapter.badge}
                  </span>

                  <button
                    type="button"
                    aria-pressed={isSelected}
                    aria-label="Inspect {chapter.title} screen"
                    onclick={() => handleChapterSelect(chapter.id)}
                    class="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-[11px] font-bold border cursor-pointer focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--accent)] after:content-[''] after:absolute after:inset-0 after:rounded-[24px]"
                    style="
                      background-color: {isSelected ? 'var(--accent-soft, rgba(157, 141, 241, 0.16))' : 'transparent'};
                      border-color: {isSelected ? 'var(--border-highlight, var(--accent))' : 'var(--border-hairline, rgba(178, 178, 178, 0.17))'};
                      color: {isSelected ? 'var(--accent)' : 'var(--text-muted)'};
                    "
                  >
                    <span
                      aria-hidden="true"
                      class="w-1.5 h-1.5 rounded-full"
                      style="background-color: {isSelected ? 'var(--accent)' : 'var(--text-muted)'};"
                    ></span>
                    <span>{isSelected ? 'Active screen' : 'Jump to screen'}</span>
                  </button>
                </div>

                <h3
                  class="mt-5 font-display text-3xl font-extrabold tracking-tight leading-tight"
                  style="color: var(--text-primary);"
                >
                  {chapter.title}
                </h3>

                <p class="mt-2 text-base font-semibold" style="color: var(--accent);">
                  {chapter.subtitle}
                </p>

                <p
                  class="mt-4 text-base leading-relaxed"
                  style="color: var(--text-secondary);"
                >
                  {chapter.description}
                </p>
              </div>

              <div>
                <ul
                  class="mt-6 pt-5 border-t space-y-3 list-none p-0 m-0"
                  style="border-color: var(--border-hairline, rgba(178, 178, 178, 0.14));"
                >
                  {#each chapter.highlights as item (item)}
                    <li
                      class="flex items-start gap-3 text-[15px]"
                      style="color: var(--text-primary);"
                    >
                      <svg
                        width="17"
                        height="17"
                        viewBox="0 0 24 24"
                        fill="none"
                        aria-hidden="true"
                        class="shrink-0 mt-0.5"
                        style="color: var(--accent);"
                      >
                        <path
                          d="M5 13L9.5 17.5L19 7.5"
                          stroke="currentColor"
                          stroke-width="2.4"
                          stroke-linecap="round"
                          stroke-linejoin="round"
                        />
                      </svg>
                      <span>{item}</span>
                    </li>
                  {/each}
                </ul>

                <div
                  class="mt-6 pt-4 border-t flex items-center justify-between text-xs font-mono"
                  style="
                    border-color: var(--border-hairline, rgba(178, 178, 178, 0.12));
                    color: var(--text-muted);
                  "
                >
                  <span>Chapter 0{idx + 1} / 0{DEMO_CHAPTERS.length}</span>
                  <span style="color: {isSelected ? 'var(--accent)' : 'var(--text-muted)'};">
                    {isSelected ? 'Synced with phone preview' : 'Click or scroll to inspect'}
                  </span>
                </div>
              </div>
            </article>
          {/each}
        </div>
      </div>
    </div>
  </div>
</section>

<style>
  .chapter-card {
    will-change: transform;
  }
</style>
