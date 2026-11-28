import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  CASHIO_PRESETS,
  DEFAULT_PRESET_ID,
  getPresetById,
} from '../../src/lib/theme/presets';

const EXPECTED_PRESET_IDS = [
  'indigo_obsidian',
  'cyber_teal_original',
  'emerald_vault',
  'ocean_sapphire',
  'solar_amber',
  'royal_amethyst',
  'rose_quartz',
  'midnight_mono',
] as const;

const HEX_COLOR_RE = /^#[0-9A-F]{6}$/i;

describe('Cash-IO theme presets registry', () => {
  it('contains exactly 8 built-in presets in canonical order', () => {
    assert.equal(CASHIO_PRESETS.length, 8);
    assert.deepEqual(
      CASHIO_PRESETS.map((preset) => preset.id),
      [...EXPECTED_PRESET_IDS]
    );
  });

  it('sets indigo_obsidian (Lavender Obsidian) as the first and default preset with exact hex tokens', () => {
    assert.equal(DEFAULT_PRESET_ID, 'indigo_obsidian');
    const first = CASHIO_PRESETS[0];
    assert.ok(first);
    assert.equal(first.id, 'indigo_obsidian');
    assert.equal(first.name, 'Lavender Obsidian (Default)');
    assert.equal(first.tagline, 'Soft lavender purple & deep obsidian');
    assert.equal(first.accent, '#9D8DF1');
    assert.equal(first.accentLight, '#C4B5FD');
    assert.equal(first.accentDark, '#7C6AE6');
    assert.equal(first.darkBg, '#0B0F17');
    assert.equal(first.darkSurface, '#161D2B');
    assert.equal(first.darkSurfaceElevated, '#222C40');
    assert.equal(first.lightBg, '#EAEAEA');
    assert.equal(first.lightSurface, '#FFFFFF');
    assert.equal(first.lightSurfaceElevated, '#F3F4F6');
  });

  it('uses valid 6-digit hex color strings for every color property on all 8 presets', () => {
    const colorKeys = [
      'accent',
      'accentLight',
      'accentDark',
      'darkBg',
      'darkSurface',
      'darkSurfaceElevated',
      'lightBg',
      'lightSurface',
      'lightSurfaceElevated',
    ] as const;

    for (const preset of CASHIO_PRESETS) {
      for (const key of colorKeys) {
        assert.match(
          preset[key],
          HEX_COLOR_RE,
          `Preset "${preset.id}" property "${key}" (${preset[key]}) must be a 6-digit hex color`
        );
      }
    }
  });

  it('resolves all 8 presets by ID via getPresetById and returns undefined for unknown IDs', () => {
    for (const id of EXPECTED_PRESET_IDS) {
      const found = getPresetById(id);
      assert.ok(found, `Expected getPresetById('${id}') to return a preset`);
      assert.equal(found.id, id);
    }

    assert.equal(getPresetById('non_existent_theme'), undefined);
    assert.equal(getPresetById(''), undefined);
  });
});
