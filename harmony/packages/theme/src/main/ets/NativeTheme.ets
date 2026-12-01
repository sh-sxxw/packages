import type { CustomColors, CustomTheme } from '@kit.ArkUI';
import { SxxwColorToken } from './generated/TokenData';
import { SxxwTheme } from './Theme';

/** Native semantic mapping; component-specific roles remain available on SxxwTheme. */
export class SxxwNativeColors implements CustomColors {
  readonly brand: string;
  readonly warning: string;
  readonly alert: string;
  readonly confirm: string;
  readonly fontPrimary: string;
  readonly fontSecondary: string;
  readonly fontTertiary: string;
  readonly fontFourth: string;
  readonly fontEmphasize: string;
  readonly fontOnPrimary: string;
  readonly fontOnSecondary: string;
  readonly fontOnTertiary: string;
  readonly fontOnFourth: string;
  readonly iconPrimary: string;
  readonly iconSecondary: string;
  readonly iconTertiary: string;
  readonly iconFourth: string;
  readonly iconEmphasize: string;
  readonly backgroundPrimary: string;
  readonly backgroundSecondary: string;
  readonly backgroundTertiary: string;
  readonly backgroundFourth: string;
  readonly backgroundEmphasize: string;
  readonly compBackgroundPrimary: string;
  readonly compBackgroundSecondary: string;
  readonly compBackgroundTertiary: string;
  readonly compBackgroundEmphasize: string;
  readonly compBackgroundNeutral: string;
  readonly compEmphasizeSecondary: string;
  readonly compDivider: string;
  readonly compCommonContrary: string;
  readonly compBackgroundFocus: string;
  readonly interactiveHover: string;
  readonly interactivePressed: string;
  readonly interactiveFocus: string;
  readonly interactiveActive: string;
  readonly interactiveSelect: string;

  constructor(theme: SxxwTheme) {
    this.brand = theme.color(SxxwColorToken.brandDefault).toRGBA();
    this.warning = theme.color(SxxwColorToken.warningDefault).toRGBA();
    this.alert = theme.color(SxxwColorToken.downNegative).toRGBA();
    this.confirm = theme.color(SxxwColorToken.upPositive).toRGBA();
    this.fontPrimary = theme.color(SxxwColorToken.contentPrimary).toRGBA();
    this.fontSecondary = theme.color(SxxwColorToken.contentSecondary).toRGBA();
    this.fontTertiary = theme.color(SxxwColorToken.contentFaint).toRGBA();
    this.fontFourth = theme.color(SxxwColorToken.contentDisabled).toRGBA();
    this.fontEmphasize = this.brand;
    this.fontOnPrimary = theme.color(SxxwColorToken.contentInverse).toRGBA();
    this.fontOnSecondary = this.fontOnPrimary;
    this.fontOnTertiary = this.fontOnPrimary;
    this.fontOnFourth = this.fontOnPrimary;
    this.iconPrimary = this.fontPrimary;
    this.iconSecondary = this.fontSecondary;
    this.iconTertiary = this.fontTertiary;
    this.iconFourth = this.fontFourth;
    this.iconEmphasize = this.brand;
    this.backgroundPrimary = theme.color(SxxwColorToken.backgroundPage).toRGBA();
    this.backgroundSecondary = theme.color(SxxwColorToken.backgroundTerm).toRGBA();
    this.backgroundTertiary = theme.color(SxxwColorToken.backgroundWidget).toRGBA();
    this.backgroundFourth = theme.color(SxxwColorToken.backgroundCard).toRGBA();
    this.backgroundEmphasize = this.brand;
    this.compBackgroundPrimary = this.backgroundTertiary;
    this.compBackgroundSecondary = theme.color(SxxwColorToken.backgroundControl).toRGBA();
    this.compBackgroundTertiary = theme.color(SxxwColorToken.backgroundInput).toRGBA();
    this.compBackgroundEmphasize = this.brand;
    this.compBackgroundNeutral = theme.color(SxxwColorToken.backgroundBtn).toRGBA();
    this.compEmphasizeSecondary = theme.color(SxxwColorToken.brandDefaultOpacity).toRGBA();
    this.compDivider = theme.color(SxxwColorToken.borderPrimary).toRGBA();
    this.compCommonContrary = theme.color(SxxwColorToken.contentContrast).toRGBA();
    this.compBackgroundFocus = theme.color(SxxwColorToken.brandRangeOpacity).toRGBA();
    this.interactiveHover = theme.color(SxxwColorToken.overlayHover).toRGBA();
    this.interactivePressed = theme.color(SxxwColorToken.brandDefaultOpacity).toRGBA();
    this.interactiveFocus = this.compBackgroundFocus;
    this.interactiveActive = this.brand;
    this.interactiveSelect = theme.color(SxxwColorToken.brandDefaultOpacity).toRGBA();
  }
}

/** API 12 compatible: update colors on appearance changes, without API 20 darkColors. */
export class SxxwNativeTheme implements CustomTheme {
  colors: CustomColors;
  constructor(theme: SxxwTheme) { this.colors = new SxxwNativeColors(theme); }
}
