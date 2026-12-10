import { SxxwAppearance, SxxwColorToken, SxxwComponentColorToken, SxxwTheme, SxxwTypography, SxxwTypographyRole } from '@sxxw/theme';
import { SxxwButtonVariant, SxxwElementSize, SxxwStatusTone } from './ElementModels';

/** Explicit values win over the injected theme; undefined inherits it. */
export class SxxwElementStyle {
  background: string | undefined = undefined;
  foreground: string | undefined = undefined;
  outline: string | undefined = undefined;
  radius: number | undefined = undefined;
  padding: number | undefined = undefined;
  fontSize: number | undefined = undefined;
}

export function elementColor(theme: SxxwTheme, token: SxxwColorToken): string { return theme.color(token).toRGBA(); }
export function elementRole(theme: SxxwTheme, token: SxxwComponentColorToken): string { return theme.componentColor(token).toRGBA(); }
export function elementInputRadius(theme: SxxwTheme): number {
  const inputOverride: number | undefined = theme.config.overrides.scalar('radius.input');
  return inputOverride ?? theme.scalar(theme.appearance === SxxwAppearance.Dark ? 'radius.r8' : 'radius.r4');
}
export function elementButtonFont(theme: SxxwTheme, size: SxxwElementSize | undefined): number {
  if (size === undefined) { return new SxxwTypography(theme, SxxwTypographyRole.LabelLarge).sizeFp; }
  return theme.scalar(size <= 32 ? 'font.size.s12' : size <= 40 ? 'font.size.s14' : 'font.size.s16');
}
export function elementButtonPadding(theme: SxxwTheme, size: SxxwElementSize | undefined): number {
  if (size === undefined) { return theme.scalar('spacing.base'); }
  return theme.scalar(size === 28 ? 'spacing.s8' : size <= 36 ? 'spacing.s12' : size === 40 ? 'spacing.s16' : 'spacing.s20');
}
export function elementButtonRadius(theme: SxxwTheme, size: SxxwElementSize | undefined): number {
  if (size === undefined) { return theme.scalar('radius.button'); }
  return theme.scalar(size <= 32 ? 'radius.r4' : size <= 40 ? 'radius.r8' : 'radius.r12');
}
export function elementWeight(theme: SxxwTheme, heading: boolean = false): number {
  return Math.round(theme.scalar(heading ? 'font.weight.heading' : 'font.weight.body') / 100) * 100;
}
export function elementButtonWeight(theme: SxxwTheme, size: SxxwElementSize | undefined): number {
  return size === undefined ? new SxxwTypography(theme, SxxwTypographyRole.LabelLarge).weight : elementWeight(theme, size > 40);
}
export function elementButtonBackground(theme: SxxwTheme, variant: SxxwButtonVariant, disabled: boolean, loading: boolean, highlighted: boolean): string {
  if (variant === SxxwButtonVariant.Outlined || variant === SxxwButtonVariant.Text) {
    return highlighted && !disabled && !loading ? elementColor(theme, SxxwColorToken.overlayHover) : 'transparent';
  }
  if (loading && variant === SxxwButtonVariant.Filled) { return elementRole(theme, SxxwComponentColorToken.buttonLoadingBackground); }
  if (disabled || loading) { return elementRole(theme, SxxwComponentColorToken.buttonDisabledBackground); }
  if (variant === SxxwButtonVariant.Tonal) {
    return elementRole(theme, highlighted ? SxxwComponentColorToken.buttonTonalHover : SxxwComponentColorToken.buttonTonalBackground);
  }
  return elementColor(theme, highlighted ? SxxwColorToken.brandDefaultDim : SxxwColorToken.brandDefault);
}
export function elementButtonForeground(theme: SxxwTheme, variant: SxxwButtonVariant, disabled: boolean, loading: boolean): string {
  if (loading && variant === SxxwButtonVariant.Filled) { return elementRole(theme, SxxwComponentColorToken.buttonLoadingForeground); }
  if (disabled || loading) { return elementRole(theme, SxxwComponentColorToken.buttonDisabledForeground); }
  return elementColor(theme, variant === SxxwButtonVariant.Filled ? SxxwColorToken.contentInverse : variant === SxxwButtonVariant.Tonal || variant === SxxwButtonVariant.Outlined ? SxxwColorToken.contentPrimary : SxxwColorToken.brandDefault);
}
export function elementToneColor(theme: SxxwTheme, tone: SxxwStatusTone): string {
  return elementColor(theme, tone === SxxwStatusTone.Success ? SxxwColorToken.upPositive : tone === SxxwStatusTone.Error ? SxxwColorToken.downNegative : tone === SxxwStatusTone.Warning ? (theme.appearance === SxxwAppearance.Light ? SxxwColorToken.warningDefaultHover : SxxwColorToken.warningDefault) : SxxwColorToken.brandDefault);
}
export function elementToneFill(theme: SxxwTheme, tone: SxxwStatusTone): string {
  return elementColor(theme, tone === SxxwStatusTone.Success ? SxxwColorToken.upPositiveOpacity : tone === SxxwStatusTone.Error ? SxxwColorToken.downNegativeOpacity : tone === SxxwStatusTone.Warning ? SxxwColorToken.warningDefaultOpacity : SxxwColorToken.brandDefaultOpacity);
}
