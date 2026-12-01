/** An immutable sRGB color. Alpha stays a floating-point value until rendering. */
export class SxxwColor {
  readonly red: number;
  readonly green: number;
  readonly blue: number;
  readonly alpha: number;

  constructor(red: number, green: number, blue: number, alpha: number = 1) {
    const channels: number[] = [red, green, blue];
    for (const value of channels) {
      if (!Number.isFinite(value) || value < 0 || value > 255) {
        throw new Error('RGB channels must be finite values from 0 to 255');
      }
    }
    if (!Number.isFinite(alpha) || alpha < 0 || alpha > 1) {
      throw new Error('Alpha must be a finite value from 0 to 1');
    }
    this.red = red;
    this.green = green;
    this.blue = blue;
    this.alpha = alpha;
  }

  static fromChannels(channels: number[]): SxxwColor {
    if (channels.length !== 4) {
      throw new Error('A color requires exactly four RGBA channels');
    }
    return new SxxwColor(channels[0], channels[1], channels[2], channels[3]);
  }

  /** Shared token literals use RRGGBBAA, rather than ArkUI's AARRGGBB. */
  static fromHex(value: string): SxxwColor {
    if (!/^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/.test(value)) {
      throw new Error('Expected #RRGGBB or #RRGGBBAA');
    }
    return new SxxwColor(
      parseInt(value.substring(1, 3), 16),
      parseInt(value.substring(3, 5), 16),
      parseInt(value.substring(5, 7), 16),
      value.length === 9 ? parseInt(value.substring(7, 9), 16) / 255 : 1
    );
  }

  withAlpha(alpha: number): SxxwColor {
    return new SxxwColor(this.red, this.green, this.blue, alpha);
  }

  toRGBA(): string {
    return `rgba(${this.red},${this.green},${this.blue},${this.alpha})`;
  }

  channels(): number[] {
    return [this.red, this.green, this.blue, this.alpha];
  }
}
