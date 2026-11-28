import {
  CASHIO_PRESETS,
  DEFAULT_PRESET_ID,
  getPresetById,
  type CashIOThemePreset,
} from './presets';

export type ThemeMode = 'dark' | 'light';

export interface ThemeStorage {
  getItem(key: string): string | null;
  setItem(key: string, value: string): void;
}

export interface ThemeController {
  readonly preset: CashIOThemePreset;
  readonly mode: ThemeMode;
  selectPreset(id: string): void;
  setMode(mode: ThemeMode): void;
  toggleMode(): void;
  reset(): void;
  toCssVars(): Record<string, string>;
}

export const THEME_STORAGE_KEY = 'cashio_site_theme_v1';

const DEFAULT_MODE: ThemeMode = 'dark';
const DARK_INK = '#0B0F17';
const LIGHT_INK = '#FFFFFF';

function getDefaultPreset(): CashIOThemePreset {
  return getPresetById(DEFAULT_PRESET_ID) ?? CASHIO_PRESETS[0];
}

function parseHexRgb(hex: string): [number, number, number] {
  const normalized = hex.replace('#', '');
  const r = Number.parseInt(normalized.slice(0, 2), 16);
  const g = Number.parseInt(normalized.slice(2, 4), 16);
  const b = Number.parseInt(normalized.slice(4, 6), 16);
  return [r, g, b];
}

function hexToRgba(hex: string, alpha: number): string {
  const [r, g, b] = parseHexRgb(hex);
  return `rgba(${r}, ${g}, ${b}, ${alpha})`;
}

function linearizeChannel(channel255: number): number {
  const c = channel255 / 255;
  return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
}

function relativeLuminance(hex: string): number {
  const [r, g, b] = parseHexRgb(hex);
  return (
    0.2126 * linearizeChannel(r) +
    0.7152 * linearizeChannel(g) +
    0.0722 * linearizeChannel(b)
  );
}

function contrastRatio(lumA: number, lumB: number): number {
  const lighter = Math.max(lumA, lumB);
  const darker = Math.min(lumA, lumB);
  return (lighter + 0.05) / (darker + 0.05);
}

/** Chooses dark obsidian ink or crisp white for maximum WCAG contrast on an accent fill. */
export function computeOnAccent(accentHex: string): string {
  const accentLum = relativeLuminance(accentHex);
  const darkLum = relativeLuminance(DARK_INK);
  const whiteLum = 1;
  return contrastRatio(accentLum, darkLum) >= contrastRatio(accentLum, whiteLum)
    ? DARK_INK
    : LIGHT_INK;
}

/** Builds the complete CSS custom property map for a preset + mode pair. */
export function buildCssVars(
  preset: CashIOThemePreset,
  mode: ThemeMode
): Record<string, string> {
  if (mode === 'light') {
    const activeAccent = preset.accentDark;
    return {
      '--bg-primary': preset.lightBg,
      '--bg-surface': preset.lightSurface,
      '--bg-elevated': preset.lightSurfaceElevated,
      '--bg-glass': hexToRgba(preset.lightSurface, 0.94),
      '--accent': activeAccent,
      '--accent-light': preset.accent,
      '--accent-dark': preset.accentDark,
      '--accent-soft': hexToRgba(activeAccent, 0.12),
      '--border-hairline': '#B2B2B2',
      '--border-highlight': activeAccent,
      '--text-primary': '#3C4048',
      '--text-secondary': '#6B7280',
      '--text-muted': '#9CA3AF',
      '--status-income': activeAccent,
      '--status-expense': '#DC2626',
      '--on-accent': computeOnAccent(activeAccent),
    };
  }

  return {
    '--bg-primary': preset.darkBg,
    '--bg-surface': preset.darkSurface,
    '--bg-elevated': preset.darkSurfaceElevated,
    '--bg-glass': hexToRgba(preset.darkSurface, 0.88),
    '--accent': preset.accent,
    '--accent-light': preset.accentLight,
    '--accent-dark': preset.accentDark,
    '--accent-soft': hexToRgba(preset.accent, 0.16),
    '--border-hairline': 'rgba(178, 178, 178, 0.17)',
    '--border-highlight': hexToRgba(preset.accent, 0.45),
    '--text-primary': '#EAEAEA',
    '--text-secondary': '#B2B2B2',
    '--text-muted': '#8C929D',
    '--status-income': preset.accent,
    '--status-expense': '#EF4444',
    '--on-accent': computeOnAccent(preset.accent),
  };
}

function loadPersistedState(storage?: ThemeStorage): {
  preset: CashIOThemePreset;
  mode: ThemeMode;
} {
  const fallback = { preset: getDefaultPreset(), mode: DEFAULT_MODE };
  if (!storage) return fallback;

  try {
    const raw = storage.getItem(THEME_STORAGE_KEY);
    if (!raw) return fallback;

    const parsed: unknown = JSON.parse(raw);
    if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
      return fallback;
    }

    const record = parsed as Record<string, unknown>;
    const presetId = record.presetId;
    const mode = record.mode;

    const resolvedPreset =
      typeof presetId === 'string' ? getPresetById(presetId) : undefined;
    const resolvedMode =
      mode === 'dark' || mode === 'light' ? mode : undefined;

    if (!resolvedPreset || !resolvedMode) {
      return fallback;
    }

    return { preset: resolvedPreset, mode: resolvedMode };
  } catch {
    return fallback;
  }
}

function persistState(
  storage: ThemeStorage | undefined,
  presetId: string,
  mode: ThemeMode
): void {
  if (!storage) return;
  try {
    storage.setItem(THEME_STORAGE_KEY, JSON.stringify({ presetId, mode }));
  } catch {
    // Ignore storage quota or private-browsing write failures
  }
}

/** Creates a framework-agnostic Cash-IO theme controller with safe storage persistence. */
export function createThemeController(storage?: ThemeStorage): ThemeController {
  const initial = loadPersistedState(storage);
  let activePreset: CashIOThemePreset = initial.preset;
  let activeMode: ThemeMode = initial.mode;

  return {
    get preset(): CashIOThemePreset {
      return activePreset;
    },
    get mode(): ThemeMode {
      return activeMode;
    },
    selectPreset(id: string): void {
      const match = getPresetById(id);
      if (!match) return;
      activePreset = match;
      persistState(storage, activePreset.id, activeMode);
    },
    setMode(mode: ThemeMode): void {
      if (mode !== 'dark' && mode !== 'light') return;
      activeMode = mode;
      persistState(storage, activePreset.id, activeMode);
    },
    toggleMode(): void {
      activeMode = activeMode === 'dark' ? 'light' : 'dark';
      persistState(storage, activePreset.id, activeMode);
    },
    reset(): void {
      activePreset = getDefaultPreset();
      activeMode = DEFAULT_MODE;
      persistState(storage, activePreset.id, activeMode);
    },
    toCssVars(): Record<string, string> {
      return buildCssVars(activePreset, activeMode);
    },
  };
}
