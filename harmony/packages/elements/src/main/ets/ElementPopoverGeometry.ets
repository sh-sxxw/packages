/** Internal window-local bounds in vp; no screen-global singleton or newer Popup API. */
export class SxxwPopoverViewport {
  readonly left: number;
  readonly top: number;
  readonly right: number;
  readonly bottom: number;
  constructor(width: number, height: number, insetLeft: number = 0, insetTop: number = 0, insetRight: number = 0, insetBottom: number = 0, keyboardHeight: number = 0) {
    this.left = Math.max(0, insetLeft) + 12; this.top = Math.max(0, insetTop) + 12;
    this.right = Math.max(this.left + 1, width - Math.max(0, insetRight) - 12);
    this.bottom = Math.max(this.top + 1, height - Math.max(0, insetBottom, keyboardHeight) - 12);
  }
  get width(): number { return this.right - this.left; }
  get height(): number { return this.bottom - this.top; }
  /** Native Popup does the preferred placement/flip; fit the measured surface afterwards. */
  offsetX(baseX: number, width: number): number { return this.offset(baseX, width, this.left, this.right); }
  offsetY(baseY: number, height: number): number { return this.offset(baseY, height, this.top, this.bottom); }
  private offset(position: number, extent: number, minimum: number, maximum: number): number {
    const target: number = Math.max(minimum, Math.min(maximum - Math.min(extent, maximum - minimum), position));
    return Math.round((target - position) * 100) / 100;
  }
}

export function sxxwPopoverContentWidth(publicMaximum: number, viewportWidth: number, padding: number): number {
  return Math.max(0, Math.min(publicMaximum, viewportWidth) - 2 * padding);
}
