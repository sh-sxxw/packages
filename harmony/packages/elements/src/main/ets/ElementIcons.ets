import { SxxwColorToken, SxxwTheme } from '@sxxw/theme';

export enum SxxwElementIconKind { None = 'none', Search = 'search', Eye = 'eye', EyeOff = 'eyeOff', Close = 'close', Clear = 'clear', Back = 'back', ChevronDown = 'chevronDown', Sun = 'sun', Moon = 'moon', Calendar = 'calendar', Ellipsis = 'ellipsis', Glyph = 'glyph' }

/** Original 16vp geometry. Path command numbers are physical px, unlike its layout/stroke. */
@Component
export struct SxxwElementIcon {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop kind: SxxwElementIconKind = SxxwElementIconKind.Glyph;
  @Prop glyph: string = '';
  @Prop iconSize: number = 16;
  @Prop color: string | undefined = undefined;
  private iconColor(): string { return this.color ?? this.theme.color(SxxwColorToken.contentSecondary).toRGBA(); }
  private path(commands: string): string {
    const scale: number = this.getUIContext().vp2px(this.iconSize / 16);
    // These paths use M/L/C/Z coordinates only: no arc flags or angles to scale.
    return commands.replace(/[0-9.]+/g, (coordinate: string): string => `${Number(coordinate) * scale}`);
  }
  private geometry(): string {
    if (this.kind === SxxwElementIconKind.Search) {
      return 'M7 1.5 C10.038 1.5 12.5 3.962 12.5 7 C12.5 10.038 10.038 12.5 7 12.5 C3.962 12.5 1.5 10.038 1.5 7 C1.5 3.962 3.962 1.5 7 1.5 M11 11 L15 15';
    }
    if (this.kind === SxxwElementIconKind.Eye || this.kind === SxxwElementIconKind.EyeOff) {
      return 'M1 8 C4 2 12 2 15 8 C12 14 4 14 1 8 M10.5 8 C10.5 9.38 9.38 10.5 8 10.5 C6.62 10.5 5.5 9.38 5.5 8 C5.5 6.62 6.62 5.5 8 5.5 C9.38 5.5 10.5 6.62 10.5 8' + (this.kind === SxxwElementIconKind.EyeOff ? ' M2 1 L14 15' : '');
    }
    if (this.kind === SxxwElementIconKind.Close) { return 'M3 3 L13 13 M13 3 L3 13'; }
    if (this.kind === SxxwElementIconKind.Clear) {
      return 'M15 8 C15 11.866 11.866 15 8 15 C4.134 15 1 11.866 1 8 C1 4.134 4.134 1 8 1 C11.866 1 15 4.134 15 8 Z M4 5 L7 8 L4 11 L5 12 L8 9 L11 12 L12 11 L9 8 L12 5 L11 4 L8 7 L5 4 Z';
    }
    if (this.kind === SxxwElementIconKind.Back) { return 'M10 2 L4 8 L10 14'; }
    if (this.kind === SxxwElementIconKind.Calendar) { return 'M3 3.5 L13 3.5 L13 14 L3 14 Z M3 6.5 L13 6.5 M5.5 1.5 L5.5 5 M10.5 1.5 L10.5 5'; }
    if (this.kind === SxxwElementIconKind.Ellipsis) { return 'M2 8 L2.01 8 M8 8 L8.01 8 M14 8 L14.01 8'; }
    if (this.kind === SxxwElementIconKind.ChevronDown) { return 'M3 5.5 L8 10.5 L13 5.5'; }
    if (this.kind === SxxwElementIconKind.Sun) {
      return 'M8 4.5 C9.933 4.5 11.5 6.067 11.5 8 C11.5 9.933 9.933 11.5 8 11.5 C6.067 11.5 4.5 9.933 4.5 8 C4.5 6.067 6.067 4.5 8 4.5 M8 0 L8 2 M8 14 L8 16 M0 8 L2 8 M14 8 L16 8 M2 2 L3.5 3.5 M12.5 12.5 L14 14 M2 14 L3.5 12.5 M12.5 3.5 L14 2';
    }
    if (this.kind === SxxwElementIconKind.Moon) {
      return 'M13.5 10.5 C10.5 15 4 14 2.5 9.5 C1 5 4 1.5 7 1.5 C3.5 5 7 12.5 13.5 10.5';
    }
    return '';
  }
  build() {
    Stack() {
      if (this.kind === SxxwElementIconKind.Glyph) {
        Text(this.glyph).fontSize(this.iconSize).fontColor(this.iconColor())
      } else {
        Path().commands(this.path(this.geometry())).width(this.iconSize).height(this.iconSize)
          .fill(this.kind === SxxwElementIconKind.Clear ? this.iconColor() : 'transparent')
          .stroke(this.kind === SxxwElementIconKind.Clear ? 'transparent' : this.iconColor()).strokeWidth(this.kind === SxxwElementIconKind.Clear ? 0 : (this.kind === SxxwElementIconKind.Ellipsis ? 2 : 1.5) * this.iconSize / 16)
          .strokeLineCap(LineCapStyle.Round).strokeLineJoin(LineJoinStyle.Round)
      }
    }.width(this.iconSize).height(this.iconSize).accessibilityLevel('no')
  }
}
