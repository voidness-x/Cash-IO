/// <reference types="svelte" />

import type { CashIOThemePreset } from './presets';
import {
  buildCssVars,
  createThemeController,
  type ThemeController,
  type ThemeMode,
  type ThemeStorage,
} from './themeCore';

function getBrowserStorage(): ThemeStorage | undefined {
  if (typeof window === 'undefined') return undefined;
  try {
    return window.localStorage;
  } catch {
    return undefined;
  }
}

/**
 * Creates a Svelte 5 rune-backed reactive theme store wrapping `createThemeController`.
 */
export function createReactiveThemeStore(
  storage: ThemeStorage | undefined = getBrowserStorage()
): ThemeController {
  const core = createThemeController(storage);
  let activePreset = $state<CashIOThemePreset>(core.preset);
  let activeMode = $state<ThemeMode>(core.mode);

  const sync = (): void => {
    activePreset = core.preset;
    activeMode = core.mode;
  };

  return {
    get preset(): CashIOThemePreset {
      return activePreset;
    },
    get mode(): ThemeMode {
      return activeMode;
    },
    selectPreset(id: string): void {
      core.selectPreset(id);
      sync();
    },
    setMode(mode: ThemeMode): void {
      core.setMode(mode);
      sync();
    },
    toggleMode(): void {
      core.toggleMode();
      sync();
    },
    reset(): void {
      core.reset();
      sync();
    },
    toCssVars(): Record<string, string> {
      return buildCssVars(activePreset, activeMode);
    },
  };
}

/** Shared singleton reactive theme store for the Cash-IO landing site. */
export const themeStore: ThemeController = createReactiveThemeStore();

/**
 * Applies the active theme CSS variables, `data-theme`, `data-mode`, and `.dark`
 * class onto `target` (defaults to `document.documentElement`).
 */
export function applyThemeToDocument(
  target?: HTMLElement,
  controller: ThemeController = themeStore
): void {
  if (typeof document === 'undefined') return;
  const el = target ?? document.documentElement;
  const vars = controller.toCssVars();

  for (const [name, value] of Object.entries(vars)) {
    el.style.setProperty(name, value);
  }

  el.setAttribute('data-theme', controller.preset.id);
  el.setAttribute('data-mode', controller.mode);
  el.classList.toggle('dark', controller.mode === 'dark');

  if (el === document.documentElement) {
    const themeColorMeta = document.querySelector('meta[name="theme-color"]');
    if (themeColorMeta) {
      themeColorMeta.setAttribute('content', vars['--bg-primary']);
    }
  }
}
