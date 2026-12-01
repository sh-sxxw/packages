import { SxxwTheme } from './Theme';

export enum SxxwTypographyRole {
  DisplayLarge = 'displayLarge', DisplayMedium = 'displayMedium', DisplaySmall = 'displaySmall',
  HeadlineLarge = 'headlineLarge', HeadlineMedium = 'headlineMedium', HeadlineSmall = 'headlineSmall',
  TitleLarge = 'titleLarge', TitleMedium = 'titleMedium', TitleSmall = 'titleSmall',
  BodyLarge = 'bodyLarge', BodyMedium = 'bodyMedium', BodySmall = 'bodySmall',
  LabelLarge = 'labelLarge', LabelMedium = 'labelMedium', LabelSmall = 'labelSmall'
}

/** Sizes are fp for text; the ratio is independent of whether the text currently wraps. */
export class SxxwTypography {
  readonly sizeFp: number;
  readonly weight: number;
  readonly lineHeightRatio: number;

  constructor(theme: SxxwTheme, role: SxxwTypographyRole) {
    const prefix: string = `typography.${role}`;
    this.sizeFp = theme.scalar(`${prefix}.size`);
    this.weight = Math.round(theme.scalar(`${prefix}.weight`) / 100) * 100;
    this.lineHeightRatio = theme.scalar(`${prefix}.lineHeight`);
  }

  get lineHeightFp(): number { return this.sizeFp * this.lineHeightRatio; }
}

export enum SxxwMotionCurveRole {
  EaseOut = 'easeOut', EaseIn = 'easeIn', EaseStandard = 'easeStandard', EaseSpring = 'easeSpring'
}

export class SxxwMotionCurve {
  readonly x1: number;
  readonly y1: number;
  readonly x2: number;
  readonly y2: number;

  constructor(theme: SxxwTheme, role: SxxwMotionCurveRole) {
    const prefix: string = `motion.curve.${role}`;
    this.x1 = theme.scalar(`${prefix}.x1`);
    this.y1 = theme.scalar(`${prefix}.y1`);
    this.x2 = theme.scalar(`${prefix}.x2`);
    this.y2 = theme.scalar(`${prefix}.y2`);
  }
}
