export interface RevealCardsOptions {
  staggerMs?: number;
  threshold?: number;
  rootMargin?: string;
}

/**
 * Observes a container's `[data-reveal-card]` elements and reveals them
 * sequentially (one by one) with Enjaz-inspired blur-dissolve CSS transitions
 * as the container enters view.
 * Immediately reveals everything when `prefers-reduced-motion: reduce` is active
 * or when IntersectionObserver is unavailable.
 */
export function observeRevealCards(
  container: HTMLElement,
  options: RevealCardsOptions = {}
): () => void {
  const cards = Array.from(container.querySelectorAll<HTMLElement>('[data-reveal-card]'));
  if (cards.length === 0) return () => {};

  const staggerMs = options.staggerMs ?? 135;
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

  const triggerSequentialReveal = (): void => {
    cards.forEach((card, index) => {
      if (card.classList.contains('is-revealed')) return;
      const timer = setTimeout(() => {
        pendingTimers.delete(timer);
        card.classList.add('is-revealed');
      }, index * staggerMs);
      pendingTimers.add(timer);
    });
  };

  const rect = container.getBoundingClientRect();
  if (rect.top < window.innerHeight * 0.94) {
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
      threshold: options.threshold ?? 0.06,
      rootMargin: options.rootMargin ?? '0px 0px -4% 0px',
    }
  );

  observer.observe(container);

  return () => {
    observer.disconnect();
    for (const timer of pendingTimers) clearTimeout(timer);
    pendingTimers.clear();
  };
}
