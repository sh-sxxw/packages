/** Component motion recipes; independent of clocks, widgets, and business values. */
export function motionClamp(value: number): number { return Math.max(0, Math.min(1, value)); }
export function motionLerp(from: number, to: number, progress: number): number { return from + (to - from) * progress; }
function cubicCoordinate(t: number, a: number, b: number): number {
  const inverse: number = 1 - t;
  return 3 * inverse * inverse * t * a + 3 * inverse * t * t * b + t * t * t;
}
export function motionBezier(progress: number, x1: number, y1: number, x2: number, y2: number): number {
  if (progress <= 0 || progress >= 1) { return motionClamp(progress); }
  let low: number = 0;
  let high: number = 1;
  for (let index: number = 0; index < 16; index++) {
    const middle: number = (low + high) / 2;
    if (cubicCoordinate(middle, x1, x2) < progress) { low = middle; } else { high = middle; }
  }
  return cubicCoordinate((low + high) / 2, y1, y2);
}
export function motionStandard(progress: number): number { return motionBezier(progress, 0.4, 0, 0.2, 1); }
export function motionOut(progress: number): number { return motionBezier(progress, 0.16, 1, 0.3, 1); }
export function motionSpring(progress: number): number { return motionBezier(progress, 0.34, 1.56, 0.64, 1); }
export function motionEase(progress: number): number { return motionBezier(progress, 0.25, 0.1, 0.25, 1); }
export function motionEaseIn(progress: number): number { return motionBezier(progress, 0.42, 0, 1, 1); }
export function motionEaseOut(progress: number): number { return motionBezier(progress, 0, 0, 0.58, 1); }

export class SxxwMotionRect {
  readonly x: number;
  readonly y: number;
  readonly width: number;
  readonly height: number;
  constructor(x: number = 0, y: number = 0, width: number = 0, height: number = 0) {
    this.x = x; this.y = y; this.width = width; this.height = height;
  }
  same(other: SxxwMotionRect): boolean {
    return Math.abs(this.x - other.x) < 0.01 && Math.abs(this.y - other.y) < 0.01 &&
      Math.abs(this.width - other.width) < 0.01 && Math.abs(this.height - other.height) < 0.01;
  }
}
export function motionRect(from: SxxwMotionRect, to: SxxwMotionRect, progress: number): SxxwMotionRect {
  return new SxxwMotionRect(motionLerp(from.x, to.x, progress), motionLerp(from.y, to.y, progress),
    Math.max(0, motionLerp(from.width, to.width, progress)), Math.max(0, motionLerp(from.height, to.height, progress)));
}
