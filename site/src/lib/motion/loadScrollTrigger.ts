import type gsapType from 'gsap';
import type { ScrollTrigger as ScrollTriggerType } from 'gsap/ScrollTrigger';

export interface GsapScrollTriggerBundle {
  gsap: typeof gsapType;
  ScrollTrigger: typeof ScrollTriggerType;
}

let cachedBundle: Promise<GsapScrollTriggerBundle> | undefined;

/**
 * Lazily loads GSAP and ScrollTrigger into a single async chunk so above-the-fold
 * paint and initial hydration stay lightweight while preserving full cleanup.
 */
export function loadGsapScrollTrigger(): Promise<GsapScrollTriggerBundle> {
  if (!cachedBundle) {
    cachedBundle = import('./gsapBundle');
  }
  return cachedBundle;
}
