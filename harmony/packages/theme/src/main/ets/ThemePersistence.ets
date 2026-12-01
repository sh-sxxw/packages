import { SxxwColor } from './ThemeColor';
import { SxxwThemeConfig, SxxwThemeMode, SxxwThemeOverrides } from './ThemeConfig';

/** Host-owned storage. No preferences file, database or application singleton is created. */
export interface SxxwThemeStorage {
  load(): Promise<string | undefined>;
  save(value: string): Promise<void>;
}

interface StoredColor { key: string; rgba: number[]; }
interface StoredScalar { key: string; value: number; }
interface StoredTheme {
  version: number;
  presetId: string;
  mode: SxxwThemeMode;
  colors: StoredColor[];
  components: StoredColor[];
  semantics: StoredColor[];
  scalars: StoredScalar[];
}

function encodeColors(values: Map<string, SxxwColor>): StoredColor[] {
  const entries: StoredColor[] = [];
  values.forEach((color: SxxwColor, key: string) => {
    const entry: StoredColor = { key: key, rgba: color.channels() };
    entries.push(entry);
  });
  return entries;
}

function decodeColors(entries: StoredColor[]): Map<string, SxxwColor> {
  if (!Array.isArray(entries)) { throw new Error('Invalid color overrides'); }
  const values: Map<string, SxxwColor> = new Map<string, SxxwColor>();
  for (const entry of entries) {
    if (entry === null || typeof entry !== 'object' || typeof entry.key !== 'string' ||
      !Array.isArray(entry.rgba) || entry.rgba.some((channel: number) => typeof channel !== 'number') ||
      values.has(entry.key)) {
      throw new Error('Invalid or duplicate color override');
    }
    values.set(entry.key, SxxwColor.fromChannels(entry.rgba));
  }
  return values;
}

export function encodeSxxwTheme(config: SxxwThemeConfig): string {
  const scalars: StoredScalar[] = [];
  config.overrides.scalarEntries().forEach((value: number, key: string) => {
    const entry: StoredScalar = { key: key, value: value };
    scalars.push(entry);
  });
  const stored: StoredTheme = {
    version: 1,
    presetId: config.presetId,
    mode: config.mode,
    colors: encodeColors(config.overrides.colorEntries()),
    components: encodeColors(config.overrides.componentEntries()),
    semantics: encodeColors(config.overrides.semanticEntries()),
    scalars: scalars
  };
  return JSON.stringify(stored);
}

export function decodeSxxwTheme(value: string): SxxwThemeConfig {
  const data: StoredTheme = JSON.parse(value) as StoredTheme;
  if (data === null || typeof data !== 'object' || data.version !== 1 ||
    typeof data.presetId !== 'string' || !Array.isArray(data.scalars)) {
    throw new Error('Unsupported or invalid theme storage snapshot');
  }
  const scalars: Map<string, number> = new Map<string, number>();
  for (const entry of data.scalars) {
    if (entry === null || typeof entry !== 'object' || typeof entry.key !== 'string' ||
      typeof entry.value !== 'number' || scalars.has(entry.key)) {
      throw new Error('Invalid or duplicate scalar override');
    }
    scalars.set(entry.key, entry.value);
  }
  return new SxxwThemeConfig(data.mode,
    new SxxwThemeOverrides(decodeColors(data.colors), decodeColors(data.components),
      decodeColors(data.semantics), scalars), data.presetId);
}
