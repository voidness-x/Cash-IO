export interface RevealCardsOptions {
  staggerMs?: number;
  threshold?: number;
  rootMargin?: string;
}

/**
 * Observes a container's `[data-reveal-card]` elements and reveals them
 * sequentially (one by one) with CSS transitions as the container enters view.
 * Immediately reveals everything when `prefers-reduced-motion: reduce` is active
 * or when IntersectionObserver is unavailable.
 */
export function observeRevealCards(
  container: HTMLElement,
  options: RevealCardsOptions = {}
): () => void {
  const cards = Array.from(container.querySelectorAll<HTMLElement>('[data-reveal-card]'));
  if (cards.length === 0) return () => {};

  const staggerMs = options.staggerMs ?? 110;
  const reducedMotion =
    typeof window !== 'undefined' &&
    typeof window.matchMedia === 'function' &&
    window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  const revealAllNow = (): void => {
    for (const card of cards) {
      card.style.removeProperty('--reveal-delay');
      card.classList.add('is-revealed');
    }
  };

  if (reducedMotion || typeof IntersectionObserver === 'undefined') {
    revealAllNow();
    return () => {};
  }

  // Observe each card individually or batch per-container in strict DOM order so
  // cards always fade in one-by-one sequentially.
  const pendingTimers = new Set<ReturnType<typeof setTimeout>>();

  const triggerSequentialReveal = (): void => {
    cards.forEach((card, index) => {
      if (card.classList.contains('is-revealed')) return;
      card.style.setProperty('--reveal-delay', `${index * staggerMs}ms`);
      const timer = setTimeout(() => {
        pendingTimers.delete(timer);
        card.classList.add('is-revealed');
      }, index * staggerMs);
      pendingTimers.add(timer);
    });
  };

  // If container is already in or above the viewport on mount, reveal immediately in sequence
  const rect = container.getBoundingClientRect();
  if (rect.top < window.innerHeight * 0.96) {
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
      threshold: options.threshold ?? 0.08,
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
