import { SxxwColor } from './ThemeColor';
import { SxxwColorToken, SxxwComponentColorToken, SxxwTokenData } from './generated/TokenData';

export enum SxxwThemeMode {
  System = 'system',
  Light = 'light',
  Dark = 'dark'
}

export enum SxxwAppearance {
  Light = 'light',
  Dark = 'dark'
}

function validateAppearance(appearance: SxxwAppearance): void {
  if (appearance !== SxxwAppearance.Light && appearance !== SxxwAppearance.Dark) {
    throw new Error('Unknown theme appearance');
  }
}

function scopedKey(token: string, appearance: SxxwAppearance): string {
  validateAppearance(appearance);
  return `${appearance}|${token}`;
}

/** All constructor maps are defensively copied. Functional edits never mutate a prior value. */
export class SxxwThemeOverrides {
  private readonly colors: Map<string, SxxwColor>;
  private readonly components: Map<string, SxxwColor>;
  private readonly semantics: Map<string, SxxwColor>;
  private readonly scalars: Map<string, number>;

  constructor(
    colors: Map<string, SxxwColor> = new Map<string, SxxwColor>(),
    components: Map<string, SxxwColor> = new Map<string, SxxwColor>(),
    semantics: Map<string, SxxwColor> = new Map<string, SxxwColor>(),
    scalars: Map<string, number> = new Map<string, number>()
  ) {
    this.colors = new Map<string, SxxwColor>();
    this.components = new Map<string, SxxwColor>();
    this.semantics = new Map<string, SxxwColor>();
    this.scalars = new Map<string, number>();
    colors.forEach((color: SxxwColor, key: string) => {
      this.validateColorKey(key);
      this.colors.set(key, new SxxwColor(color.red, color.green, color.blue, color.alpha));
    });
    components.forEach((color: SxxwColor, key: string) => {
      this.validateComponentKey(key);
      this.components.set(key, new SxxwColor(color.red, color.green, color.blue, color.alpha));
    });
    semantics.forEach((color: SxxwColor, key: string) => {
      this.validateSemanticKey(key);
      this.semantics.set(key, new SxxwColor(color.red, color.green, color.blue, color.alpha));
    });
    scalars.forEach((value: number, key: string) => {
      this.validateScalar(key, value);
      this.scalars.set(key, value);
    });
    const mobile: number = this.effectiveScalar('breakpoint.mobile');
    const tablet: number = this.effectiveScalar('breakpoint.tablet');
    const desktop: number = this.effectiveScalar('breakpoint.desktop');
    if (!(mobile < tablet && tablet < desktop)) {
      throw new Error('Breakpoints must satisfy mobile < tablet < desktop');
    }
  }

  private effectiveScalar(key: string): number {
    const value: number | undefined = this.scalars.get(key);
    const baseline: number | undefined = SxxwTokenData.scalars.get(key);
    if (value !== undefined) { return value; }
    if (baseline === undefined) { throw new Error('Missing scalar baseline'); }
    return baseline;
  }

  private validateScalar(key: string, value: number): void {
    if (!SxxwTokenData.scalars.has(key) || !Number.isFinite(value)) {
      throw new Error('Unknown or non-finite scalar override');
    }
    if (key.startsWith('motion.curve.')) {
      if ((key.endsWith('.x1') || key.endsWith('.x2')) && (value < 0 || value > 1)) {
        throw new Error('Bezier x coordinates must be between 0 and 1');
      }
      return;
    }
    if (key.startsWith('font.weight.') || (key.startsWith('typography.') && key.endsWith('.weight'))) {
      if (value < 100 || value > 900) { throw new Error('Font weights must be between 100 and 900'); }
      return;
    }
    if (key === 'radius.circle') {
      if (value < 0 || value > 0.5) { throw new Error('Circle ratio must be between 0 and 0.5'); }
      return;
    }
    const positive: boolean = key.startsWith('font.') || key.startsWith('typography.') ||
      key.startsWith('breakpoint.') || key === 'control.height' || key === 'control.iconSize';
    if (positive ? value <= 0 : value < 0) { throw new Error('Invalid scalar override range'); }
  }

  private validateColorKey(key: string): void {
    const parts: string[] = key.split('|');
    if (parts.length !== 2 || (parts[0] !== 'light' && parts[0] !== 'dark') ||
      !SxxwTokenData.lightColors.has(parts[1])) {
      throw new Error('Unknown color override token or appearance');
    }
  }

  private validateComponentKey(key: string): void {
    const parts: string[] = key.split('|');
    if (parts.length !== 2 || (parts[0] !== 'light' && parts[0] !== 'dark') ||
      !SxxwTokenData.lightComponentColors.has(parts[1])) {
      throw new Error('Unknown component override token or appearance');
    }
  }

  private validateSemanticKey(key: string): void {
    const parts: string[] = key.split('|');
    if (parts.length !== 2 || (parts[0] !== 'light' && parts[0] !== 'dark') ||
      !SxxwTokenData.lightSemanticColors.has(parts[1])) {
      throw new Error('Unknown semantic override token or appearance');
    }
  }

  color(token: SxxwColorToken, appearance: SxxwAppearance): SxxwColor | undefined {
    return this.colors.get(scopedKey(token, appearance));
  }

  componentColor(token: SxxwComponentColorToken, appearance: SxxwAppearance): SxxwColor | undefined {
    return this.components.get(scopedKey(token, appearance));
  }

  semanticColor(token: string, appearance: SxxwAppearance): SxxwColor | undefined {
    return this.semantics.get(scopedKey(token, appearance));
  }

  scalar(token: string): number | undefined {
    return this.scalars.get(token);
  }

  withColor(token: SxxwColorToken, color: SxxwColor, appearance?: SxxwAppearance): SxxwThemeOverrides {
    const values = new Map<string, SxxwColor>(this.colors);
    this.editColor(values, token, color, appearance);
    return new SxxwThemeOverrides(values, this.components, this.semantics, this.scalars);
  }

  withoutColor(token: SxxwColorToken, appearance?: SxxwAppearance): SxxwThemeOverrides {
    const values = new Map<string, SxxwColor>(this.colors);
    this.editColor(values, token, undefined, appearance);
    return new SxxwThemeOverrides(values, this.components, this.semantics, this.scalars);
  }

  withComponentColor(token: SxxwComponentColorToken, color: SxxwColor,
    appearance?: SxxwAppearance): SxxwThemeOverrides {
    const values = new Map<string, SxxwColor>(this.components);
    this.editColor(values, token, color, appearance);
    return new SxxwThemeOverrides(this.colors, values, this.semantics, this.scalars);
  }

  withoutComponentColor(token: SxxwComponentColorToken, appearance?: SxxwAppearance): SxxwThemeOverrides {
    const values = new Map<string, SxxwColor>(this.components);
    this.editColor(values, token, undefined, appearance);
    return new SxxwThemeOverrides(this.colors, values, this.semantics, this.scalars);
  }

  withSemanticColor(token: string, color: SxxwColor, appearance?: SxxwAppearance): SxxwThemeOverrides {
    const values = new Map<string, SxxwColor>(this.semantics);
    this.editColor(values, token, color, appearance);
    return new SxxwThemeOverrides(this.colors, this.components, values, this.scalars);
  }

  withoutSemanticColor(token: string, appearance?: SxxwAppearance): SxxwThemeOverrides {
    const values = new Map<string, SxxwColor>(this.semantics);
    this.editColor(values, token, undefined, appearance);
    return new SxxwThemeOverrides(this.colors, this.components, values, this.scalars);
  }

  withScalar(token: string, value: number): SxxwThemeOverrides {
    const values = new Map<string, number>(this.scalars);
    values.set(token, value);
    return new SxxwThemeOverrides(this.colors, this.components, this.semantics, values);
  }

  withoutScalar(token: string): SxxwThemeOverrides {
    const values = new Map<string, number>(this.scalars);
    values.delete(token);
    return new SxxwThemeOverrides(this.colors, this.components, this.semantics, values);
  }

  resetColors(): SxxwThemeOverrides {
    return new SxxwThemeOverrides(undefined, undefined, undefined, this.scalars);
  }

  resetScalars(): SxxwThemeOverrides {
    return new SxxwThemeOverrides(this.colors, this.components, this.semantics);
  }

  merging(local: SxxwThemeOverrides): SxxwThemeOverrides {
    const colors = new Map<string, SxxwColor>(this.colors);
    const components = new Map<string, SxxwColor>(this.components);
    const semantics = new Map<string, SxxwColor>(this.semantics);
    const scalars = new Map<string, number>(this.scalars);
    local.colors.forEach((value: SxxwColor, key: string) => { colors.set(key, value); });
    local.components.forEach((value: SxxwColor, key: string) => { components.set(key, value); });
    local.semantics.forEach((value: SxxwColor, key: string) => { semantics.set(key, value); });
    local.scalars.forEach((value: number, key: string) => { scalars.set(key, value); });
    return new SxxwThemeOverrides(colors, components, semantics, scalars);
  }

  private editColor(values: Map<string, SxxwColor>, token: string, color?: SxxwColor,
    appearance?: SxxwAppearance): void {
    const modes: SxxwAppearance[] = appearance === undefined ?
      [SxxwAppearance.Light, SxxwAppearance.Dark] : [appearance];
    modes.forEach((mode: SxxwAppearance) => {
      const key: string = scopedKey(token, mode);
      if (color === undefined) {
        values.delete(key);
      } else {
        values.set(key, color);
      }
    });
  }

  /** Copies for persistence; mutating them cannot change this configuration. */
  colorEntries(): Map<string, SxxwColor> { return new Map<string, SxxwColor>(this.colors); }
  componentEntries(): Map<string, SxxwColor> { return new Map<string, SxxwColor>(this.components); }
  semanticEntries(): Map<string, SxxwColor> { return new Map<string, SxxwColor>(this.semantics); }
  scalarEntries(): Map<string, number> { return new Map<string, number>(this.scalars); }
}

export class SxxwThemeConfig {
  readonly mode: SxxwThemeMode;
  readonly overrides: SxxwThemeOverrides;
  readonly presetId: string;

  constructor(mode: SxxwThemeMode = SxxwThemeMode.System,
    overrides: SxxwThemeOverrides = new SxxwThemeOverrides(), presetId: string = 'standard') {
    if (mode !== SxxwThemeMode.System && mode !== SxxwThemeMode.Light && mode !== SxxwThemeMode.Dark) {
      throw new Error('Unknown theme mode');
    }
    if (presetId !== 'standard') {
      throw new Error('Unknown theme preset');
    }
    this.mode = mode;
    this.overrides = overrides;
    this.presetId = presetId;
  }

  withMode(mode: SxxwThemeMode): SxxwThemeConfig {
    return new SxxwThemeConfig(mode, this.overrides, this.presetId);
  }

  withOverrides(overrides: SxxwThemeOverrides): SxxwThemeConfig {
    return new SxxwThemeConfig(this.mode, overrides, this.presetId);
  }
}
