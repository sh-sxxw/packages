/** Stable IDs are values, never indexes. Callbacks return the original item. */
export class SxxwElementOption {
  readonly id: string;
  readonly label: string;
  readonly disabled: boolean;
  constructor(id: string, label: string, disabled: boolean = false) {
    if (id.length === 0 || label.length === 0) { throw new Error('An option needs a stable ID and accessible label'); }
    this.id = id; this.label = label; this.disabled = disabled;
  }
}

export function validateSxxwOptions(options: SxxwElementOption[]): void {
  const ids: Set<string> = new Set<string>();
  options.forEach((option: SxxwElementOption): void => {
    if (ids.has(option.id)) { throw new Error(`Duplicate option ID: ${option.id}`); }
    ids.add(option.id);
  });
}

/** Presentation data changes recreate only that item; selection value remains its stable ID. */
export function sxxwOptionRenderKey(option: SxxwElementOption): string {
  return `${option.id.length}:${option.id}${option.label.length}:${option.label}${option.disabled ? '1' : '0'}`;
}

export function sxxwCanOpenMenu(options: SxxwElementOption[]): boolean {
  validateSxxwOptions(options);
  return options.some((option: SxxwElementOption): boolean => !option.disabled);
}

export enum SxxwButtonVariant { Filled = 'filled', Tonal = 'tonal', Outlined = 'outlined', Text = 'text' }
export enum SxxwElementSize { XS = 28, SM = 32, MD = 36, LG = 40, XL = 48 }
export enum SxxwStatusTone { Info = 'info', Success = 'success', Warning = 'warning', Error = 'error' }
export enum SxxwSegmentedVariant { Brand = 'brand', Neutral = 'neutral', Ghost = 'ghost' }
export enum SxxwSegmentedSize { SM = 'sm', MD = 'md' }
export enum SxxwSwitchSize { SM = 'sm', MD = 'md' }
export enum SxxwStateKind { Empty = 'empty', Error = 'error', Loading = 'loading' }
export enum SxxwDismissReason { Cancel = 'cancel', CloseButton = 'closeButton', Back = 'back', Backdrop = 'backdrop', Programmatic = 'programmatic', Unmounted = 'unmounted' }
export enum SxxwModalRecipe { Dialog = 'dialog', Sheet = 'sheet', ChoiceSheet = 'choiceSheet' }
export enum SxxwPresentationKind { Action = 'action', Selected = 'selected', Cancelled = 'cancelled' }

export class SxxwElementAction {
  readonly id: string;
  readonly label: string;
  readonly variant: SxxwButtonVariant;
  readonly disabled: boolean;
  constructor(id: string, label: string, variant: SxxwButtonVariant = SxxwButtonVariant.Filled, disabled: boolean = false) {
    if (id.length === 0 || label.length === 0) { throw new Error('An action needs an ID and accessible label'); }
    this.id = id; this.label = label; this.variant = variant; this.disabled = disabled;
  }
}

export function validateSxxwActions(actions: SxxwElementAction[]): void {
  const ids: Set<string> = new Set<string>();
  actions.forEach((action: SxxwElementAction): void => {
    if (ids.has(action.id)) { throw new Error(`Duplicate action ID: ${action.id}`); }
    ids.add(action.id);
  });
}

export function sxxwActionRenderKey(action: SxxwElementAction): string {
  return `${action.id.length}:${action.id}${action.label.length}:${action.label}${action.variant}:${action.disabled ? '1' : '0'}`;
}

export class SxxwPresentationResult {
  readonly kind: SxxwPresentationKind;
  readonly actionId: string | undefined;
  readonly option: SxxwElementOption | undefined;
  readonly reason: SxxwDismissReason | undefined;
  constructor(kind: SxxwPresentationKind, actionId?: string, option?: SxxwElementOption, reason?: SxxwDismissReason) {
    this.kind = kind; this.actionId = actionId; this.option = option; this.reason = reason;
  }
}

/** One session per host/presentation; it owns no window or navigation singleton. */
export class SxxwPresentationSession {
  private openState: boolean = false;
  private pending: Promise<SxxwPresentationResult> | undefined = undefined;
  private finish: ((result: SxxwPresentationResult) => void) | undefined = undefined;
  private listeners: Map<number, () => void> = new Map<number, () => void>();
  private sequence: number = 0;
  private observerErrorHandler: ((error: Error) => void) | undefined = undefined;
  private presenterCount: number = 0;
  private closingState: boolean = false;
  private lockedResult: SxxwPresentationResult | undefined = undefined;
  private presentation: number = 0;
  constructor(onObserverError?: (error: Error) => void) { this.observerErrorHandler = onObserverError; }
  get isPresented(): boolean { return this.openState && !this.closingState; }
  get isClosing(): boolean { return this.closingState; }
  get presentationSequence(): number { return this.presentation; }
  /** A mounted presenter acknowledges native exit; a model without one settles immediately. */
  attachPresenter(): () => void {
    this.presenterCount++;
    let attached: boolean = true;
    return (): void => {
      if (!attached) { return; }
      attached = false; this.presenterCount--;
      if (this.presenterCount === 0 && this.openState) {
        if (!this.closingState) { this.cancel(SxxwDismissReason.Unmounted); }
        else { this.acknowledgeDismissal(this.presentation); }
      }
    };
  }
  open(): Promise<SxxwPresentationResult> {
    if (this.openState && this.pending !== undefined) { return this.pending; }
    const promise: Promise<SxxwPresentationResult> = new Promise<SxxwPresentationResult>((resolve: (result: SxxwPresentationResult) => void): void => {
      this.finish = resolve;
    });
    this.pending = promise;
    this.presentation++;
    this.openState = true; this.notify();
    return promise;
  }
  action(actionId: string): boolean {
    if (actionId.length === 0) { throw new Error('An action result needs a stable ID'); }
    return this.complete(new SxxwPresentationResult(SxxwPresentationKind.Action, actionId));
  }
  select(option: SxxwElementOption): boolean {
    if (option.disabled) { return false; }
    return this.complete(new SxxwPresentationResult(SxxwPresentationKind.Selected, undefined, option));
  }
  cancel(reason: SxxwDismissReason = SxxwDismissReason.Programmatic): boolean {
    return this.complete(new SxxwPresentationResult(SxxwPresentationKind.Cancelled, undefined, undefined, reason));
  }
  subscribe(listener: () => void): () => void {
    const id: number = ++this.sequence;
    this.listeners.set(id, listener);
    return (): void => { this.listeners.delete(id); };
  }
  private complete(result: SxxwPresentationResult): boolean {
    if (!this.openState || this.closingState) { return false; }
    this.closingState = true; this.lockedResult = result;
    if (this.presenterCount === 0) { return this.acknowledgeDismissal(this.presentation); }
    this.notify(); return true;
  }
  /** An old native window cannot settle a subsequently opened presentation. */
  acknowledgeDismissal(presentation: number): boolean {
    const result: SxxwPresentationResult | undefined = this.lockedResult;
    if (presentation !== this.presentation || !this.closingState || result === undefined) { return false; }
    this.openState = false;
    this.closingState = false; this.lockedResult = undefined;
    const resolve: ((result: SxxwPresentationResult) => void) | undefined = this.finish;
    this.finish = undefined; this.pending = undefined;
    if (resolve !== undefined) { resolve(result); }
    this.notify(); return true;
  }
  private notify(): void {
    Array.from(this.listeners.values()).forEach((listener: () => void): void => {
      try { listener(); } catch (error) {
        const report: ((error: Error) => void) | undefined = this.observerErrorHandler;
        if (report !== undefined) { try { report(error as Error); } catch (_ignored) {} }
      }
    });
  }
}
