/**
 * Frame-rate-independent inertial smooth wheel scrolling (60Hz / 100Hz / 144Hz+).
 * - Fixes async browser `scroll` event cancellation by tracking `lastWrittenY`
 *   instead of a synchronous boolean flag.
 * - Preserves native `position: sticky`, native `window.scrollY`, inner scrollables,
 *   keyboard navigation, scrollbar drags, touch devices, and `prefers-reduced-motion`.
 */
export interface SmoothScrollOptions {
  /** Exponential damping rate per second (higher = snappier, lower = heavier). Default: 10.5 */
  damping?: number;
  /** Wheel delta multiplier. Default: 1.15 */
  wheelMultiplier?: number;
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

  const damping = options.damping ?? 10.5;
  const wheelMultiplier = options.wheelMultiplier ?? 1.15;

  let currentY = window.scrollY;
  let targetY = window.scrollY;
  let lastWrittenY = window.scrollY;
  let lastFrameTime: number | null = null;
  let rafId: number | null = null;

  const maxScroll = (): number =>
    Math.max(0, document.documentElement.scrollHeight - window.innerHeight);

  const clampTarget = (value: number): number => Math.min(maxScroll(), Math.max(0, value));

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

    currentY = stepSmoothScroll(currentY, targetY, dtSeconds, damping);
    lastWrittenY = currentY;
    window.scrollTo({ top: currentY, behavior: 'instant' });

    if (Math.abs(targetY - currentY) >= 0.4) {
      rafId = window.requestAnimationFrame(tick);
    } else {
      rafId = null;
      lastFrameTime = null;
    }
  };

  const start = (): void => {
    if (rafId === null) {
      lastFrameTime = null;
      rafId = window.requestAnimationFrame(tick);
    }
  };

  const onWheel = (event: WheelEvent): void => {
    if (event.ctrlKey || event.metaKey || reducedMotionQuery.matches) return;
    if (hasScrollableAncestor(event.target, event.deltaY)) return;

    event.preventDefault();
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
    start();
  };

  const onExternalInterrupt = (): void => {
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
    // Only treat as an external scroll (e.g. scrollbar drag or programmatic jump)
    // if the browser's actual scrollY diverged meaningfully from our last written frame.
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
    currentY = window.scrollY;
    lastWrittenY = window.scrollY;
    const scrollMarginTop = parseFloat(window.getComputedStyle(dest).scrollMarginTop) || 0;
    const destTop = dest.getBoundingClientRect().top + window.scrollY - scrollMarginTop;
    targetY = clampTarget(destTop);
    window.history.pushState(null, '', hash);
    start();
  };

  const onReducedMotionChange = (): void => {
    if (reducedMotionQuery.matches) {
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
    stop();
    window.removeEventListener('wheel', onWheel);
    window.removeEventListener('scroll', onNativeScroll);
    window.removeEventListener('pointerdown', onExternalInterrupt);
    window.removeEventListener('keydown', onKeyDown);
    document.removeEventListener('click', onAnchorClick);
    reducedMotionQuery.removeEventListener('change', onReducedMotionChange);
  };
}
