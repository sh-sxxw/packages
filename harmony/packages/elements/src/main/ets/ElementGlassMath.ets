/** Independent geometry/oscillator implementation of the liquid_glass_widgets
 * 1.17.2 interaction recipe (Sebastian Degenaar, MIT). No rendering dependency. */
export const SXXW_GLASS_BAR_HEIGHT: number = 64;
export const SXXW_GLASS_PADDING: number = 20;
export const SXXW_GLASS_BOTTOM_PADDING: number = 4;
export const SXXW_GLASS_EXTENT: number = SXXW_GLASS_BAR_HEIGHT + SXXW_GLASS_PADDING + SXXW_GLASS_BOTTOM_PADDING;
const glassPillCenterY: number = SXXW_GLASS_PADDING + SXXW_GLASS_BAR_HEIGHT / 2;
const glassPillRestHeight: number = SXXW_GLASS_BAR_HEIGHT - 8;
const glassPillPressExpansion: number = 16;
const glassPillMaxDistortion: number = 0.8;
const glassPillVerticalDistortion: number = 0.3;
// The decorative capsule can extend below the measured bar at maximum press and stretch.
export const SXXW_GLASS_PILL_PAINT_HEIGHT: number = Math.ceil(glassPillCenterY +
  (glassPillRestHeight + glassPillPressExpansion) * (1 + glassPillMaxDistortion * glassPillVerticalDistortion) / 2);

export function glassClamp(value: number, low: number, high: number): number { return Math.max(low, Math.min(high, value)); }
export function validateGlassTabs(ids: string[], labels: string[], value: string): void {
  if (ids.length === 0 || ids.length !== labels.length) { throw new Error('Glass tabs must be nonempty'); }
  const unique: Set<string> = new Set<string>();
  ids.forEach((id: string, index: number): void => {
    if (id.trim().length === 0 || labels[index].trim().length === 0 || unique.has(id)) { throw new Error('Glass tabs require unique nonempty IDs and accessible labels'); }
    unique.add(id);
  });
  if (!unique.has(value)) { throw new Error('Glass value must identify a tab'); }
}
export function glassSelectedIndex(ids: string[], value: string): number {
  const index: number = ids.indexOf(value);
  if (index < 0) { throw new Error('Glass value must identify a tab'); }
  return index;
}
export function glassAlignment(index: number, count: number, rtl: boolean = false): number {
  if (count <= 1) { return 0; }
  const physical: number = rtl ? count - 1 - index : index;
  return 2 * physical / (count - 1) - 1;
}
export function glassIndexAt(x: number, width: number, count: number, rtl: boolean = false): number {
  const physical: number = glassClamp(Math.floor(x / Math.max(1, width) * count), 0, count - 1);
  return rtl ? count - 1 - physical : physical;
}
export function glassAlignmentAt(x: number, width: number, count: number): number {
  if (count <= 1) { return 0; }
  const rowWidth: number = Math.max(0, width - 8);
  const cell: number = rowWidth / count;
  const unit: number = (x - 4 - cell / 2) / Math.max(1, rowWidth - cell);
  const resisted: number = unit < 0 ? -Math.min(0.3, -unit * 0.4) : unit > 1 ? 1 + Math.min(0.3, (unit - 1) * 0.4) : unit;
  return resisted * 2 - 1;
}
export function glassReleaseIndex(alignment: number, velocity: number, width: number, count: number, rtl: boolean = false): number {
  let physical: number = glassClamp(Math.round((alignment + 1) / 2 * (count - 1)), 0, count - 1);
  const normalized: number = velocity / Math.max(1, width);
  if (normalized > 0.5) { physical = Math.min(count - 1, physical + 1); }
  else if (normalized < -0.5) { physical = Math.max(0, physical - 1); }
  return rtl ? count - 1 - physical : physical;
}
/** ArkUI touch timestamps are nanoseconds. A missing lift uses the last drag position. */
export class SxxwGlassDragSample {
  private x: number;
  private time: number;
  private velocity: number = 0;
  constructor(x: number, time: number) { this.x = x; this.time = time; }

  move(x: number, time: number): number {
    const delta: number = x - this.x;
    this.velocity = this.speed(delta, time - this.time);
    this.x = x; this.time = time;
    return delta;
  }

  private speed(delta: number, elapsed: number): number {
    const velocity: number = elapsed > 0 ? delta / (elapsed / 1e9) : 0;
    return Number.isFinite(velocity) ? velocity : 0;
  }

  private releaseVelocity(x: number, time: number): number {
    const elapsed: number = time - this.time;
    if (!Number.isFinite(elapsed) || elapsed < 0 || elapsed > 40000000) { return 0; }
    const delta: number = x - this.x;
    if (!Number.isFinite(delta)) { return 0; }
    if (delta === 0) { return this.velocity; }
    if (elapsed === 0) { return Math.sign(delta) === Math.sign(this.velocity) ? this.velocity : 0; }
    return this.speed(delta, elapsed);
  }

  release(x: number | undefined, time: number, lastAlignment: number, width: number, count: number, rtl: boolean): number {
    if (x === undefined || !Number.isFinite(x)) { return glassReleaseIndex(lastAlignment, 0, width, count, rtl); }
    return glassReleaseIndex(glassAlignmentAt(x, width, count), this.releaseVelocity(x, time), width, count, rtl);
  }
}

/** The host request follows a frame with visible selection movement. */
export class SxxwGlassSelectionCue {
  readonly index: number;
  readonly alignment: number;
  readonly icons: number[];
  private origin: number;
  private originIcons: number[];
  constructor(index: number, alignment: number, icons: number[], origin: number, originIcons: number[]) {
    this.index = index; this.alignment = alignment; this.icons = icons; this.origin = origin; this.originIcons = originIcons;
  }

  isVisible(alignment: number, icons: number[], width: number): boolean {
    const remaining: number = Math.abs(alignment - this.alignment);
    const motion: number = Math.abs(this.origin - this.alignment) - remaining;
    const rowWidth: number = Math.max(0, width - 8);
    if (motion * (rowWidth - rowWidth / this.icons.length) / 2 >= 1) { return true; }
    let complete: boolean = remaining === 0;
    for (let index = 0; index < this.icons.length; index++) {
      const remainingIcon: number = Math.abs(icons[index] - this.icons[index]);
      if (Math.abs(this.originIcons[index] - this.icons[index]) - remainingIcon >= 0.03) { return true; }
      complete = complete && remainingIcon === 0;
    }
    return complete;
  }
}
export function glassContentScale(alignment: number, logicalIndex: number, count: number, intensity: number, rtl: boolean = false): number {
  const physical: number = rtl ? count - 1 - logicalIndex : logicalIndex;
  const pillIndex: number = count <= 1 ? 0 : (alignment + 1) / 2 * (count - 1);
  const t: number = 1 - glassClamp((Math.abs(pillIndex - physical) - 0.52) / 0.36, 0, 1);
  return 1 + 0.15 * glassClamp(intensity, 0, 1) * t * t * (3 - 2 * t);
}
export class SxxwGlassSample {
  readonly value: number;
  readonly velocity: number;
  constructor(value: number, velocity: number) { this.value = value; this.velocity = velocity; }
}
/** Response is a physical period, not a hard animation duration. */
export class SxxwGlassSpring {
  readonly from: number;
  readonly to: number;
  readonly velocity: number;
  readonly response: number;
  readonly bounce: number;
  readonly lifetime: number;
  constructor(from: number, to: number, velocity: number, response: number, bounce: number) {
    if (!Number.isFinite(from) || !Number.isFinite(to) || !Number.isFinite(velocity) || !Number.isFinite(response) || !Number.isFinite(bounce) || response <= 0 || bounce < 0 || bounce >= 1) { throw new Error('Invalid glass spring'); }
    this.from = from; this.to = to; this.velocity = velocity; this.response = response; this.bounce = bounce;
    // Three response periods are a settling envelope, not the response itself.
    // Extend it for unusually high retarget velocities until both tolerances fit.
    let duration: number = response * 3;
    let sample: SxxwGlassSample = this.evolve(duration);
    while (Math.abs(sample.value - to) > 0.0001 || Math.abs(sample.velocity) > 0.001) {
      duration *= 1.5; sample = this.evolve(duration);
    }
    this.lifetime = duration;
  }
  sample(elapsed: number): SxxwGlassSample {
    if (elapsed >= this.lifetime) { return new SxxwGlassSample(this.to, 0); }
    return this.evolve(elapsed);
  }
  private evolve(elapsed: number): SxxwGlassSample {
    const time: number = Math.max(0, elapsed) / 1000;
    const omega: number = 2 * Math.PI / (this.response / 1000);
    const damping: number = 1 - this.bounce;
    const delta: number = this.from - this.to;
    if (damping >= 0.999999) {
      const b: number = this.velocity + omega * delta, decay: number = Math.exp(-omega * time);
      return new SxxwGlassSample(this.to + (delta + b * time) * decay, (b - omega * (delta + b * time)) * decay);
    }
    const frequency: number = omega * Math.sqrt(1 - damping * damping), decay: number = Math.exp(-damping * omega * time);
    const b: number = (this.velocity + damping * omega * delta) / frequency;
    const wave: number = delta * Math.cos(frequency * time) + b * Math.sin(frequency * time);
    const derivative: number = -delta * frequency * Math.sin(frequency * time) + b * frequency * Math.cos(frequency * time);
    return new SxxwGlassSample(this.to + decay * wave, decay * (derivative - damping * omega * wave));
  }
}
export class SxxwGlassPill {
  readonly x: number; readonly y: number; readonly width: number; readonly height: number;
  readonly radiusX: number; readonly radiusY: number;
  constructor(x: number, y: number, width: number, height: number, radiusX: number, radiusY: number) {
    this.x = x; this.y = y; this.width = width; this.height = height; this.radiusX = radiusX; this.radiusY = radiusY;
  }
}
export function glassPill(width: number, count: number, alignment: number, intensity: number, velocity: number, sway: number, animate: boolean): SxxwGlassPill {
  const press: number = glassClamp(intensity, 0, 1), rowWidth: number = Math.max(0, width - 8), cell: number = rowWidth / Math.max(1, count);
  const center: number = count <= 1 ? width / 2 : 4 + cell / 2 + (alignment + 1) / 2 * (rowWidth - cell);
  const distortion: number = animate ? Math.min(1, Math.abs(velocity) / 10) * glassPillMaxDistortion : 0;
  const sx: number = 1 - distortion * 0.5, sy: number = 1 + distortion * glassPillVerticalDistortion;
  const expandedWidth: number = cell + 24 * press, expandedHeight: number = glassPillRestHeight + glassPillPressExpansion * press;
  return new SxxwGlassPill(center + sway - expandedWidth * sx / 2, glassPillCenterY - expandedHeight * sy / 2,
    expandedWidth * sx, expandedHeight * sy, Math.min(28, expandedHeight / 2) * sx, Math.min(28, expandedHeight / 2) * sy);
}
/** SVG paths use physical pixels. Reversing the inner contour gives a
 * nonzero-winding inverse clip without a newer fill-rule API. */
export function glassPillPath(pill: SxxwGlassPill, scale: number = 1, reverse: boolean = false): string {
  const x: number = pill.x * scale, y: number = pill.y * scale, w: number = pill.width * scale, h: number = pill.height * scale;
  const rx: number = Math.min(w / 2, pill.radiusX * scale), ry: number = Math.min(h / 2, pill.radiusY * scale), k: number = 0.5522847498307936;
  if (reverse) {
    return `M${x + rx} ${y} C${x + rx * (1 - k)} ${y} ${x} ${y + ry * (1 - k)} ${x} ${y + ry} L${x} ${y + h - ry} C${x} ${y + h - ry * (1 - k)} ${x + rx * (1 - k)} ${y + h} ${x + rx} ${y + h} L${x + w - rx} ${y + h} C${x + w - rx * (1 - k)} ${y + h} ${x + w} ${y + h - ry * (1 - k)} ${x + w} ${y + h - ry} L${x + w} ${y + ry} C${x + w} ${y + ry * (1 - k)} ${x + w - rx * (1 - k)} ${y} ${x + w - rx} ${y} Z`;
  }
  return `M${x + rx} ${y} L${x + w - rx} ${y} C${x + w - rx * (1 - k)} ${y} ${x + w} ${y + ry * (1 - k)} ${x + w} ${y + ry} L${x + w} ${y + h - ry} C${x + w} ${y + h - ry * (1 - k)} ${x + w - rx * (1 - k)} ${y + h} ${x + w - rx} ${y + h} L${x + rx} ${y + h} C${x + rx * (1 - k)} ${y + h} ${x} ${y + h - ry * (1 - k)} ${x} ${y + h - ry} L${x} ${y + ry} C${x} ${y + ry * (1 - k)} ${x + rx * (1 - k)} ${y} ${x + rx} ${y} Z`;
}
export function glassInversePath(width: number, pill: SxxwGlassPill, scale: number = 1): string {
  const height: number = SXXW_GLASS_EXTENT * scale;
  return `M0 0 L${width * scale} 0 L${width * scale} ${height} L0 ${height} Z ` + glassPillPath(pill, scale, true);
}
