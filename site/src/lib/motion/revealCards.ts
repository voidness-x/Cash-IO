export interface RevealCardsOptions {
  staggerMs?: number;
  threshold?: number;
  rootMargin?: string;
}

/**
 * Observes a container's `[data-reveal-card]` elements and reveals them
 * slowly, one by one, once the grid is visibly on screen.
 * Immediately reveals everything when `prefers-reduced-motion: reduce` is active
 * or when IntersectionObserver is unavailable.
 */
export function observeRevealCards(
  container: HTMLElement,
  options: RevealCardsOptions = {}
): () => void {
  const cards = Array.from(container.querySelectorAll<HTMLElement>('[data-reveal-card]'));
  if (cards.length === 0) return () => {};

  const staggerMs = options.staggerMs ?? 220;
  const reducedMotion =
    typeof window !== 'undefined' &&
    typeof window.matchMedia === 'function' &&
    window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  const revealAllNow = (): void => {
    for (const card of cards) {
      card.classList.add('is-revealed');
    }
  };

  if (reducedMotion || typeof IntersectionObserver === 'undefined') {
    revealAllNow();
    return () => {};
  }

  const pendingTimers = new Set<ReturnType<typeof setTimeout>>();
  let started = false;

  const triggerSequentialReveal = (): void => {
    if (started) return;
    started = true;

    // Wait one rAF so browser paints initial opacity:0 state before transitioning
    window.requestAnimationFrame(() => {
      cards.forEach((card, index) => {
        if (card.classList.contains('is-revealed')) return;
        const timer = setTimeout(() => {
          pendingTimers.delete(timer);
          card.classList.add('is-revealed');
        }, index * staggerMs);
        pendingTimers.add(timer);
      });
    });
  };

  // Check if container is already meaningfully visible in the viewport on mount
  const rect = container.getBoundingClientRect();
  if (rect.top < window.innerHeight * 0.82 && rect.bottom > window.innerHeight * 0.15) {
    triggerSequentialReveal();
    return () => {
      for (const timer of pendingTimers) clearTimeout(timer);
      pendingTimers.clear();
    };
  }

  const observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (entry.isIntersecting) {
          triggerSequentialReveal();
          observer.disconnect();
          break;
        }
      }
    },
    {
      threshold: options.threshold ?? 0.16,
      rootMargin: options.rootMargin ?? '0px 0px -10% 0px',
    }
  );

  observer.observe(container);

  return () => {
    observer.disconnect();
    for (const timer of pendingTimers) clearTimeout(timer);
    pendingTimers.clear();
  };
}
