import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  createThemeController,
  THEME_STORAGE_KEY,
  type ThemeStorage,
} from '../../src/lib/theme/themeCore';

function createMemoryStorage(initial: Record<string, string> = {}): ThemeStorage {
  const map = new Map<string, string>(Object.entries(initial));
  return {
    getItem(key: string): string | null {
      return map.get(key) ?? null;
    },
    setItem(key: string, value: string): void {
      map.set(key, value);
    },
  };
}

const REQUIRED_CSS_VARS = [
  '--bg-primary',
  '--bg-surface',
  '--bg-elevated',
  '--bg-glass',
  '--accent',
  '--accent-light',
  '--accent-dark',
  '--accent-soft',
  '--border-hairline',
  '--border-highlight',
  '--text-primary',
  '--text-secondary',
  '--text-muted',
  '--status-income',
  '--status-expense',
  '--on-accent',
] as const;

describe('Cash-IO themeCore controller', () => {
  it('defaults to indigo_obsidian in dark mode when storage is empty or omitted', () => {
    const noStorage = createThemeController();
    assert.equal(noStorage.preset.id, 'indigo_obsidian');
    assert.equal(noStorage.mode, 'dark');

    const emptyStorage = createThemeController(createMemoryStorage());
    assert.equal(emptyStorage.preset.id, 'indigo_obsidian');
    assert.equal(emptyStorage.mode, 'dark');
  });

  it('selectPreset updates active preset, persists to storage, and restores on reload', () => {
    const storage = createMemoryStorage();
    const controller = createThemeController(storage);

    controller.selectPreset('emerald_vault');
    assert.equal(controller.preset.id, 'emerald_vault');

    const raw = storage.getItem(THEME_STORAGE_KEY);
    assert.ok(raw, 'Expected theme preference to be persisted');
    assert.deepEqual(JSON.parse(raw), {
      presetId: 'emerald_vault',
      mode: 'dark',
    });

    const reloaded = createThemeController(storage);
    assert.equal(reloaded.preset.id, 'emerald_vault');
    assert.equal(reloaded.mode, 'dark');
  });

  it('setMode("light") switches surfaces to #EAEAEA/#FFFFFF and uses accentDark for light contrast', () => {
    const storage = createMemoryStorage();
    const controller = createThemeController(storage);
    controller.selectPreset('ocean_sapphire');
    controller.setMode('light');

    assert.equal(controller.mode, 'light');
    const vars = controller.toCssVars();
    assert.equal(vars['--bg-primary'], '#EAEAEA');
    assert.equal(vars['--bg-surface'], '#FFFFFF');
    assert.equal(vars['--bg-elevated'], '#F3F4F6');
    assert.equal(vars['--accent'], '#2563EB');
    assert.equal(vars['--status-income'], '#2563EB');
    assert.equal(vars['--on-accent'], '#FFFFFF');
  });

  it('toggleMode flips between dark and light and persists mode', () => {
    const storage = createMemoryStorage();
    const controller = createThemeController(storage);

    assert.equal(controller.mode, 'dark');
    controller.toggleMode();
    assert.equal(controller.mode, 'light');
    controller.toggleMode();
    assert.equal(controller.mode, 'dark');

    const reloaded = createThemeController(storage);
    assert.equal(reloaded.mode, 'dark');
  });

  it('toCssVars exposes all required CSS custom properties and picks high-contrast --on-accent', () => {
    const controller = createThemeController();
    const darkVars = controller.toCssVars();

    for (const cssVar of REQUIRED_CSS_VARS) {
      assert.ok(
        typeof darkVars[cssVar] === 'string' && darkVars[cssVar].length > 0,
        `Missing CSS variable "${cssVar}"`
      );
    }

    // Bright accents like Solar Amber (#F59E0B) or Titanium Frost (#38BDF8) get dark ink
    controller.selectPreset('solar_amber');
    assert.equal(controller.toCssVars()['--on-accent'], '#0B0F17');

    controller.selectPreset('midnight_mono');
    assert.equal(controller.toCssVars()['--on-accent'], '#0B0F17');

    // Deep light-mode accents like Cyber Teal dark (#007E85) or Royal Amethyst dark (#7C3AED) get white
    controller.selectPreset('cyber_teal_original');
    controller.setMode('light');
    assert.equal(controller.toCssVars()['--on-accent'], '#FFFFFF');
  });

  it('ignores selectPreset with an unknown preset ID as a safe no-op', () => {
    const storage = createMemoryStorage();
    const controller = createThemeController(storage);
    controller.selectPreset('rose_quartz');
    const beforeRaw = storage.getItem(THEME_STORAGE_KEY);

    controller.selectPreset('unknown_id');
    assert.equal(controller.preset.id, 'rose_quartz');
    assert.equal(storage.getItem(THEME_STORAGE_KEY), beforeRaw);
  });

  it('ignores setMode with invalid runtime values as a safe no-op', () => {
    const storage = createMemoryStorage();
    const controller = createThemeController(storage);
    controller.setMode('light');
    const beforeRaw = storage.getItem(THEME_STORAGE_KEY);

    for (const invalid of ['sepia', '', null, undefined, 123]) {
      controller.setMode(invalid as unknown as 'dark' | 'light');
      assert.equal(controller.mode, 'light');
      assert.equal(storage.getItem(THEME_STORAGE_KEY), beforeRaw);
    }
  });

  it('silently falls back to indigo_obsidian dark when storage holds corrupt JSON, unknown presetId, or invalid mode', () => {
    const corruptCases = [
      '{bad json',
      'null',
      '[]',
      '"indigo_obsidian"',
      JSON.stringify({ presetId: 'unknown_preset', mode: 'dark' }),
      JSON.stringify({ presetId: 'emerald_vault', mode: 'sepia' }),
      JSON.stringify({ presetId: 123, mode: true }),
    ];

    for (const corruptValue of corruptCases) {
      const storage = createMemoryStorage({ [THEME_STORAGE_KEY]: corruptValue });
      const controller = createThemeController(storage);
      assert.equal(
        controller.preset.id,
        'indigo_obsidian',
        `Expected fallback preset for corrupt payload: ${corruptValue}`
      );
      assert.equal(
        controller.mode,
        'dark',
        `Expected fallback mode for corrupt payload: ${corruptValue}`
      );
    }
  });

  it('reset() restores indigo_obsidian dark and persists the reset state', () => {
    const storage = createMemoryStorage();
    const controller = createThemeController(storage);

    controller.selectPreset('solar_amber');
    controller.setMode('light');
    assert.equal(controller.preset.id, 'solar_amber');
    assert.equal(controller.mode, 'light');

    controller.reset();
    assert.equal(controller.preset.id, 'indigo_obsidian');
    assert.equal(controller.mode, 'dark');

    const reloaded = createThemeController(storage);
    assert.equal(reloaded.preset.id, 'indigo_obsidian');
    assert.equal(reloaded.mode, 'dark');
  });
});
