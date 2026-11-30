/**
 * Frame-rate-independent inertial smooth wheel scrolling (60Hz / 100Hz / 144Hz+)
 * with gentle sticky-center section alignment for `[data-snap-section]` blocks.
 * - Preserves native `position: sticky`, native `window.scrollY`, inner scrollables,
 *   keyboard navigation, scrollbar drags, touch devices, and `prefers-reduced-motion`.
 */
export interface SmoothScrollOptions {
  /** Exponential damping rate per second (higher = snappier, lower = heavier). Default: 10.5 */
  damping?: number;
  /** Wheel delta multiplier. Default: 1.15 */
  wheelMultiplier?: number;
  /** Gently magnet-center `[data-snap-section]` sections when wheel scrolling settles. Default: true */
  stickyCenter?: boolean;
}

export function stepSmoothScroll(
  current: number,
  target: number,
  dtSeconds = 1 / 60,
  damping = 10.5
): number {
  const diff = target - current;
  if (Math.abs(diff) < 0.4) return target;
  const clampedDt = Math.min(Math.max(dtSeconds, 0.001), 0.05);
  const alpha = 1 - Math.exp(-damping * clampedDt);
  return current + diff * alpha;
}

/**
 * Computes the centered scrollY target for the nearest `[data-snap-section]`
 * within a gentle capture band (36% of viewport height) around viewport center.
 * Returns null if no snap section is close enough (e.g. inside multi-chapter `#demo`).
 */
export function computeStickyCenterTarget(
  sections: ReadonlyArray<{ top: number; height: number }>,
  scrollY: number,
  viewportHeight: number,
  maxScrollY: number
): number | null {
  // Never drag the user back up when they have scrolled to the bottom/footer area
  if (scrollY >= maxScrollY - 160) {
    return null;
  }

  const viewportCenter = scrollY + viewportHeight / 2;
  const captureRadius = viewportHeight * 0.36;

  let bestTarget: number | null = null;
  let bestDistance = Infinity;

  for (const section of sections) {
    // Only snap-center sections that fit comfortably around one viewport height
    if (section.height > viewportHeight * 1.45) continue;

    const sectionCenter = section.top + section.height / 2;
    const distance = Math.abs(sectionCenter - viewportCenter);
    if (distance <= captureRadius && distance < bestDistance) {
      bestDistance = distance;
      const desired =
        section.height <= viewportHeight
          ? sectionCenter - viewportHeight / 2
          : section.top;
      bestTarget = Math.min(maxScrollY, Math.max(0, Math.round(desired)));
    }
  }

  if (bestTarget === null || Math.abs(bestTarget - scrollY) < 4) {
    return null;
  }

  return bestTarget;
}

function hasScrollableAncestor(target: EventTarget | null, deltaY: number): boolean {
  let node = target instanceof HTMLElement ? target : null;
  while (node && node !== document.body && node !== document.documentElement) {
    const style = window.getComputedStyle(node);
    const overflowY = style.overflowY;
    if (
      (overflowY === 'auto' || overflowY === 'scroll') &&
      node.scrollHeight > node.clientHeight + 2
    ) {
      const canScrollDown = deltaY > 0 && node.scrollTop + node.clientHeight < node.scrollHeight - 1;
      const canScrollUp = deltaY < 0 && node.scrollTop > 1;
      if (canScrollDown || canScrollUp) return true;
    }
    node = node.parentElement;
  }
  return false;
}

export function initSmoothScroll(options: SmoothScrollOptions = {}): () => void {
  if (typeof window === 'undefined' || typeof document === 'undefined') return () => {};

  const reducedMotionQuery = window.matchMedia('(prefers-reduced-motion: reduce)');
  const coarsePointerQuery = window.matchMedia('(pointer: coarse)');
  if (reducedMotionQuery.matches || coarsePointerQuery.matches) {
    return () => {};
  }

  const baseDamping = options.damping ?? 10.5;
  const wheelMultiplier = options.wheelMultiplier ?? 1.15;
  const stickyCenter = options.stickyCenter ?? true;

  let activeDamping = baseDamping;
  let currentY = window.scrollY;
  let targetY = window.scrollY;
  let lastWrittenY = window.scrollY;
  let lastFrameTime: number | null = null;
  let rafId: number | null = null;
  let snapTimer: ReturnType<typeof setTimeout> | null = null;

  const maxScroll = (): number =>
    Math.max(0, document.documentElement.scrollHeight - window.innerHeight);

  const clampTarget = (value: number): number => Math.min(maxScroll(), Math.max(0, value));

  const clearSnapTimer = (): void => {
    if (snapTimer !== null) {
      clearTimeout(snapTimer);
      snapTimer = null;
    }
  };

  const stop = (): void => {
    if (rafId !== null) {
      window.cancelAnimationFrame(rafId);
      rafId = null;
    }
    lastFrameTime = null;
  };

  const tick = (now: number): void => {
    const dtSeconds = lastFrameTime === null ? 1 / 60 : (now - lastFrameTime) / 1000;
    lastFrameTime = now;

    currentY = stepSmoothScroll(currentY, targetY, dtSeconds, activeDamping);
    lastWrittenY = currentY;
    window.scrollTo({ top: currentY, behavior: 'instant' });

    if (Math.abs(targetY - currentY) >= 0.4) {
      rafId = window.requestAnimationFrame(tick);
    } else {
      rafId = null;
      lastFrameTime = null;
      activeDamping = baseDamping;
    }
  };

  const start = (dampingOverride = baseDamping): void => {
    activeDamping = dampingOverride;
    if (rafId === null) {
      lastFrameTime = null;
      rafId = window.requestAnimationFrame(tick);
    }
  };

  const scheduleStickyCenter = (): void => {
    if (!stickyCenter || reducedMotionQuery.matches) return;
    clearSnapTimer();
    snapTimer = setTimeout(() => {
      snapTimer = null;
      const snapNodes = Array.from(document.querySelectorAll<HTMLElement>('[data-snap-section]'));
      if (snapNodes.length === 0) return;

      const measured = snapNodes.map((el) => {
        const rect = el.getBoundingClientRect();
        return { top: rect.top + window.scrollY, height: rect.height };
      });

      const centered = computeStickyCenterTarget(
        measured,
        targetY,
        window.innerHeight,
        maxScroll()
      );
      if (centered !== null) {
        currentY = window.scrollY;
        lastWrittenY = currentY;
        targetY = centered;
        start(7.2);
      }
    }, 260);
  };

  const onWheel = (event: WheelEvent): void => {
    if (event.ctrlKey || event.metaKey || reducedMotionQuery.matches) return;
    if (hasScrollableAncestor(event.target, event.deltaY)) return;

    event.preventDefault();
    clearSnapTimer();

    if (rafId === null) {
      currentY = window.scrollY;
      targetY = window.scrollY;
      lastWrittenY = window.scrollY;
    }

    const deltaPx =
      event.deltaMode === 1
        ? event.deltaY * 36
        : event.deltaMode === 2
          ? event.deltaY * window.innerHeight * 0.85
          : event.deltaY;

    targetY = clampTarget(targetY + deltaPx * wheelMultiplier);
    start(baseDamping);
    scheduleStickyCenter();
  };

  const onExternalInterrupt = (): void => {
    clearSnapTimer();
    if (rafId !== null) {
      stop();
      currentY = window.scrollY;
      targetY = window.scrollY;
      lastWrittenY = window.scrollY;
    }
  };

  const onKeyDown = (event: KeyboardEvent): void => {
    if (
      event.key === 'ArrowDown' ||
      event.key === 'ArrowUp' ||
      event.key === 'PageDown' ||
      event.key === 'PageUp' ||
      event.key === 'Home' ||
      event.key === 'End' ||
      event.key === ' '
    ) {
      onExternalInterrupt();
    }
  };

  const onNativeScroll = (): void => {
    if (rafId === null) {
      currentY = window.scrollY;
      targetY = window.scrollY;
      lastWrittenY = window.scrollY;
      return;
    }
    if (Math.abs(window.scrollY - lastWrittenY) > 6) {
      onExternalInterrupt();
    }
  };

  const onAnchorClick = (event: MouseEvent): void => {
    const anchor =
      event.target instanceof Element ? event.target.closest<HTMLAnchorElement>('a[href^="#"]') : null;
    if (!anchor || reducedMotionQuery.matches) return;
    const hash = anchor.getAttribute('href');
    if (!hash || hash.length < 2) return;
    const dest = document.getElementById(hash.slice(1));
    if (!dest) return;

    event.preventDefault();
    clearSnapTimer();
    currentY = window.scrollY;
    lastWrittenY = currentY;
    const rect = dest.getBoundingClientRect();
    const sectionTop = rect.top + window.scrollY;
    const desired =
      dest.hasAttribute('data-snap-section') && rect.height <= window.innerHeight
        ? sectionTop + rect.height / 2 - window.innerHeight / 2
        : sectionTop - (parseFloat(window.getComputedStyle(dest).scrollMarginTop) || 0);
    targetY = clampTarget(desired);
    window.history.pushState(null, '', hash);
    start(baseDamping);
  };

  const onReducedMotionChange = (): void => {
    if (reducedMotionQuery.matches) {
      clearSnapTimer();
      stop();
    }
  };

  window.addEventListener('wheel', onWheel, { passive: false });
  window.addEventListener('scroll', onNativeScroll, { passive: true });
  window.addEventListener('pointerdown', onExternalInterrupt, { passive: true });
  window.addEventListener('keydown', onKeyDown, { passive: true });
  document.addEventListener('click', onAnchorClick);
  reducedMotionQuery.addEventListener('change', onReducedMotionChange);

  return () => {
    clearSnapTimer();
    stop();
    window.removeEventListener('wheel', onWheel);
    window.removeEventListener('scroll', onNativeScroll);
    window.removeEventListener('pointerdown', onExternalInterrupt);
    window.removeEventListener('keydown', onKeyDown);
    document.removeEventListener('click', onAnchorClick);
    reducedMotionQuery.removeEventListener('change', onReducedMotionChange);
  };
}
