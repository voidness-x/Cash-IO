/**
 * Lightweight Lenis-inspired inertial smooth wheel scrolling.
 * - Preserves native `position: sticky` and native `window.scrollY` (zero fixed wrapper).
 * - Automatically yields to inner scrollable containers (e.g. Theme Studio popover),
 *   keyboard navigation, scrollbar drags, touch devices, and `prefers-reduced-motion: reduce`.
 */
export interface SmoothScrollOptions {
  ease?: number;
  wheelMultiplier?: number;
}

export function stepSmoothScroll(current: number, target: number, ease = 0.08): number {
  const diff = target - current;
  if (Math.abs(diff) < 0.35) return target;
  return current + diff * ease;
}

function hasScrollableAncestor(target: EventTarget | null, deltaY: number): boolean {
  let node = target instanceof HTMLElement ? target : null;
  while (node && node !== document.body && node !== document.documentElement) {
    const style = window.getComputedStyle(node);
    const overflowY = style.overflowY;
    if ((overflowY === 'auto' || overflowY === 'scroll') && node.scrollHeight > node.clientHeight + 2) {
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

  const ease = options.ease ?? 0.075;
  const wheelMultiplier = options.wheelMultiplier ?? 0.92;

  let currentY = window.scrollY;
  let targetY = window.scrollY;
  let rafId: number | null = null;
  let isProgrammatic = false;

  const maxScroll = (): number =>
    Math.max(0, document.documentElement.scrollHeight - window.innerHeight);

  const clampTarget = (value: number): number => Math.min(maxScroll(), Math.max(0, value));

  const stop = (): void => {
    if (rafId !== null) {
      window.cancelAnimationFrame(rafId);
      rafId = null;
    }
  };

  const tick = (): void => {
    currentY = stepSmoothScroll(currentY, targetY, ease);
    isProgrammatic = true;
    window.scrollTo({ top: currentY, behavior: 'instant' });
    isProgrammatic = false;

    if (Math.abs(targetY - currentY) >= 0.35) {
      rafId = window.requestAnimationFrame(tick);
    } else {
      rafId = null;
    }
  };

  const start = (): void => {
    if (rafId === null) {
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
    }

    const deltaPx =
      event.deltaMode === 1
        ? event.deltaY * 32
        : event.deltaMode === 2
          ? event.deltaY * window.innerHeight
          : event.deltaY;

    targetY = clampTarget(targetY + deltaPx * wheelMultiplier);
    start();
  };

  const onNativeScroll = (): void => {
    if (isProgrammatic) return;
    // Sync immediately when user drags scrollbar, presses PageDown/Home/End, or Playwright scrolls
    stop();
    currentY = window.scrollY;
    targetY = window.scrollY;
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
  document.addEventListener('click', onAnchorClick);
  reducedMotionQuery.addEventListener('change', onReducedMotionChange);

  return () => {
    stop();
    window.removeEventListener('wheel', onWheel);
    window.removeEventListener('scroll', onNativeScroll);
    document.removeEventListener('click', onAnchorClick);
    reducedMotionQuery.removeEventListener('change', onReducedMotionChange);
  };
}
