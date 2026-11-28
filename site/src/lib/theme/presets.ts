export interface CashIOThemePreset {
  id: string;
  name: string;
  tagline: string;
  accent: string;
  accentLight: string;
  accentDark: string;
  darkBg: string;
  darkSurface: string;
  darkSurfaceElevated: string;
  lightBg: string;
  lightSurface: string;
  lightSurfaceElevated: string;
}

export const DEFAULT_PRESET_ID = 'indigo_obsidian' as const;

const LIGHT_SURFACE_DEFAULTS = {
  lightBg: '#EAEAEA',
  lightSurface: '#FFFFFF',
  lightSurfaceElevated: '#F3F4F6',
} as const;

/**
 * Curated 8-preset Cash-IO theme registry mirrored verbatim from
 * `lib/core/theme/theme_controller.dart` and `original_theme_snapshot.dart`.
 */
export const CASHIO_PRESETS: readonly CashIOThemePreset[] = [
  {
    id: DEFAULT_PRESET_ID,
    name: 'Lavender Obsidian (Default)',
    tagline: 'Soft lavender purple & deep obsidian',
    accent: '#9D8DF1',
    accentLight: '#C4B5FD',
    accentDark: '#7C6AE6',
    darkBg: '#0B0F17',
    darkSurface: '#161D2B',
    darkSurfaceElevated: '#222C40',
    ...LIGHT_SURFACE_DEFAULTS,
  },
  {
    id: 'cyber_teal_original',
    name: 'Cyber Teal (Original)',
    tagline: 'Classic teal glow & charcoal vault',
    accent: '#00ABB3',
    accentLight: '#4DD0D7',
    accentDark: '#007E85',
    darkBg: '#22252A',
    darkSurface: '#3C4048',
    darkSurfaceElevated: '#494E57',
    ...LIGHT_SURFACE_DEFAULTS,
  },
  {
    id: 'emerald_vault',
    name: 'Emerald Vault',
    tagline: 'Fresh wealth green & deep obsidian',
    accent: '#10B981',
    accentLight: '#34D399',
    accentDark: '#059669',
    darkBg: '#111916',
    darkSurface: '#1A2621',
    darkSurfaceElevated: '#23342D',
    ...LIGHT_SURFACE_DEFAULTS,
  },
  {
    id: 'ocean_sapphire',
    name: 'Ocean Sapphire',
    tagline: 'Crisp electric blue & midnight slate',
    accent: '#3B82F6',
    accentLight: '#60A5FA',
    accentDark: '#2563EB',
    darkBg: '#0F172A',
    darkSurface: '#1E293B',
    darkSurfaceElevated: '#2A384F',
    ...LIGHT_SURFACE_DEFAULTS,
  },
  {
    id: 'solar_amber',
    name: 'Solar Amber',
    tagline: 'Warm bullion gold & espresso dark',
    accent: '#F59E0B',
    accentLight: '#FBBF24',
    accentDark: '#D97706',
    darkBg: '#1C1917',
    darkSurface: '#292524',
    darkSurfaceElevated: '#3A3432',
    ...LIGHT_SURFACE_DEFAULTS,
  },
  {
    id: 'royal_amethyst',
    name: 'Royal Amethyst',
    tagline: 'Vibrant violet & velvet night',
    accent: '#8B5CF6',
    accentLight: '#A78BFA',
    accentDark: '#7C3AED',
    darkBg: '#141122',
    darkSurface: '#211C36',
    darkSurfaceElevated: '#2E274B',
    ...LIGHT_SURFACE_DEFAULTS,
  },
  {
    id: 'rose_quartz',
    name: 'Rose Quartz',
    tagline: 'Luminous crimson rose & deep plum',
    accent: '#F43F5E',
    accentLight: '#FB7185',
    accentDark: '#E11D48',
    darkBg: '#1C1217',
    darkSurface: '#2B1B23',
    darkSurfaceElevated: '#3A242F',
    ...LIGHT_SURFACE_DEFAULTS,
  },
  {
    id: 'midnight_mono',
    name: 'Titanium Frost',
    tagline: 'Minimalist ice blue & stealth graphite',
    accent: '#38BDF8',
    accentLight: '#7DD3FC',
    accentDark: '#0284C7',
    darkBg: '#0B0F17',
    darkSurface: '#161D2B',
    darkSurfaceElevated: '#222C40',
    ...LIGHT_SURFACE_DEFAULTS,
  },
] as const;

/** Looks up a built-in Cash-IO preset by ID. */
export function getPresetById(id: string): CashIOThemePreset | undefined {
  return CASHIO_PRESETS.find((preset) => preset.id === id);
}
