import { SxxwColor } from './ThemeColor';
import { SxxwAppearance, SxxwThemeConfig, SxxwThemeMode, SxxwThemeOverrides } from './ThemeConfig';
import { SxxwColorToken, SxxwComponentColorToken, SxxwTokenData } from './generated/TokenData';

export enum SxxwBreakpoint { Mobile = 'mobile', Tablet = 'tablet', Desktop = 'desktop', Wide = 'wide' }

/** Resolved immutable configuration for a particular system appearance. */
export class SxxwTheme {
  readonly config: SxxwThemeConfig;
  readonly appearance: SxxwAppearance;

  constructor(config: SxxwThemeConfig = new SxxwThemeConfig(),
    systemAppearance: SxxwAppearance = SxxwAppearance.Light) {
    if (systemAppearance !== SxxwAppearance.Light && systemAppearance !== SxxwAppearance.Dark) {
      throw new Error('Unknown system appearance');
    }
    this.config = config;
    this.appearance = config.mode === SxxwThemeMode.System ? systemAppearance :
      (config.mode === SxxwThemeMode.Dark ? SxxwAppearance.Dark : SxxwAppearance.Light);
  }

  /** Resolve a child layer without changing the parent or its controller. */
  withLocalOverrides(local: SxxwThemeOverrides): SxxwTheme {
    const merged = this.config.overrides.merging(local);
    return new SxxwTheme(this.config.withOverrides(merged), this.appearance);
  }

  color(token: SxxwColorToken): SxxwColor {
    const override: SxxwColor | undefined = this.config.overrides.color(token, this.appearance);
    if (override !== undefined) { return override; }
    const derived: Map<string, string> = this.appearance === SxxwAppearance.Dark ?
      SxxwTokenData.darkDerivedColors : SxxwTokenData.lightDerivedColors;
    const expression: string | undefined = derived.get(token);
    if (expression !== undefined) { return this.resolve(expression); }
    const values: Map<string, number[]> = this.appearance === SxxwAppearance.Dark ?
      SxxwTokenData.darkColors : SxxwTokenData.lightColors;
    const channels: number[] | undefined = values.get(token);
    if (channels === undefined) { throw new Error('Unknown color token'); }
    return SxxwColor.fromChannels(channels);
  }

  componentColor(token: SxxwComponentColorToken): SxxwColor {
    const override: SxxwColor | undefined = this.config.overrides.componentColor(token, this.appearance);
    if (override !== undefined) { return override; }
    const values: Map<string, string> = this.appearance === SxxwAppearance.Dark ?
      SxxwTokenData.darkComponentColors : SxxwTokenData.lightComponentColors;
    const expression: string | undefined = values.get(token);
    if (expression === undefined) { throw new Error('Unknown component color token'); }
    return this.resolve(expression);
  }

  semanticColor(token: string): SxxwColor {
    const override: SxxwColor | undefined = this.config.overrides.semanticColor(token, this.appearance);
    if (override !== undefined) { return override; }
    const values: Map<string, string> = this.appearance === SxxwAppearance.Dark ?
      SxxwTokenData.darkSemanticColors : SxxwTokenData.lightSemanticColors;
    const expression: string | undefined = values.get(token);
    if (expression === undefined) { throw new Error('Unknown semantic color token'); }
    return this.resolve(expression);
  }

  scalar(token: string): number {
    const override: number | undefined = this.config.overrides.scalar(token);
    if (override !== undefined) { return override; }
    const baseline: number | undefined = SxxwTokenData.scalars.get(token);
    if (baseline === undefined) { throw new Error('Unknown scalar token'); }
    // Role overrides win; otherwise the common foundation override propagates.
    if (token.startsWith('typography.')) {
      let source: string = '';
      if (token.endsWith('.size')) { source = `font.size.s${baseline}`; }
      if (token.endsWith('.weight')) {
        source = baseline === 400 ? 'font.weight.body' : 'font.weight.heading';
      }
      if (token.endsWith('.lineHeight')) {
        source = baseline === 1 ? 'font.lineHeight.tight' : 'font.lineHeight.relaxed';
      }
      const inherited: number | undefined = this.config.overrides.scalar(source);
      if (inherited !== undefined) { return inherited; }
    }
    return baseline;
  }

  breakpoint(width: number): SxxwBreakpoint {
    if (!Number.isFinite(width) || width < 0) { throw new Error('Width must be finite and non-negative'); }
    if (width <= this.scalar('breakpoint.mobile')) { return SxxwBreakpoint.Mobile; }
    if (width <= this.scalar('breakpoint.tablet')) { return SxxwBreakpoint.Tablet; }
    if (width <= this.scalar('breakpoint.desktop')) { return SxxwBreakpoint.Desktop; }
    return SxxwBreakpoint.Wide;
  }

  /** A circle is relative to the actual bounds, never an absolute radius of 0.5vp. */
  circleRadius(width: number, height: number): number {
    if (!Number.isFinite(width) || !Number.isFinite(height) || width < 0 || height < 0) {
      throw new Error('Bounds must be finite and non-negative');
    }
    return Math.min(width, height) * this.scalar('radius.circle');
  }

  colorTokens(): SxxwColorToken[] {
    const keys: SxxwColorToken[] = [];
    SxxwTokenData.lightColors.forEach((_value: number[], key: string) => keys.push(key as SxxwColorToken));
    return keys;
  }

  componentColorTokens(): SxxwComponentColorToken[] {
    const keys: SxxwComponentColorToken[] = [];
    SxxwTokenData.lightComponentColors.forEach((_value: string, key: string) =>
      keys.push(key as SxxwComponentColorToken));
    return keys;
  }

  semanticColorTokens(): string[] { return Array.from(SxxwTokenData.lightSemanticColors.keys()); }
  scalarTokens(): string[] { return Array.from(SxxwTokenData.scalars.keys()); }

  cssName(token: SxxwColorToken): string {
    const name: string | undefined = SxxwTokenData.cssNames.get(token);
    if (name === undefined) { throw new Error('Unknown CSS color token'); }
    return name;
  }

  private resolve(expression: string): SxxwColor {
    if (expression.startsWith('#')) { return SxxwColor.fromHex(expression); }
    const parts: string[] = expression.split('@');
    if (parts.length > 2 || parts[0].length === 0) { throw new Error('Invalid color expression'); }
    const base: SxxwColor = this.color(parts[0] as SxxwColorToken);
    if (parts.length === 1) { return base; }
    if (parts[1].length === 0) { throw new Error('Invalid alpha expression'); }
    return base.withAlpha(Number(parts[1]));
  }
}
