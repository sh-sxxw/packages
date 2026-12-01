import { SxxwAppearance, SxxwThemeConfig, SxxwThemeMode } from './ThemeConfig';
import { SxxwTheme } from './Theme';
import { decodeSxxwTheme, encodeSxxwTheme } from './ThemePersistence';
import type { SxxwThemeStorage } from './ThemePersistence';

export type SxxwThemeListener = () => void;
export type SxxwStorageErrorListener = (error: Error) => void;

/** A host-owned theme scope. UI changes are synchronous; storage is optional and FIFO. */
export class SxxwThemeController {
  private readonly initial: SxxwThemeConfig;
  private current: SxxwThemeConfig;
  private system: SxxwAppearance;
  private readonly storage: SxxwThemeStorage | undefined;
  private readonly onStorageError: SxxwStorageErrorListener | undefined;
  private readonly listeners: Set<SxxwThemeListener> = new Set<SxxwThemeListener>();
  private revision: number = 0;
  private restoreSequence: number = 0;
  private disposed: boolean = false;
  private writeTail: Promise<void> = Promise.resolve();
  private lastStorageError: Error | undefined = undefined;

  constructor(config: SxxwThemeConfig = new SxxwThemeConfig(), storage?: SxxwThemeStorage,
    onStorageError?: SxxwStorageErrorListener, systemAppearance: SxxwAppearance = SxxwAppearance.Light) {
    // Resolve once to validate the supplied appearance before publishing state.
    new SxxwTheme(config, systemAppearance);
    this.initial = config;
    this.current = config;
    this.system = systemAppearance;
    this.storage = storage;
    this.onStorageError = onStorageError;
  }

  get config(): SxxwThemeConfig { return this.current; }
  get theme(): SxxwTheme { return new SxxwTheme(this.current, this.system); }
  get systemAppearance(): SxxwAppearance { return this.system; }
  get isDisposed(): boolean { return this.disposed; }
  get storageError(): Error | undefined { return this.lastStorageError; }

  subscribe(listener: SxxwThemeListener): () => void {
    this.checkAlive();
    this.listeners.add(listener);
    return (): void => { this.listeners.delete(listener); };
  }

  setConfig(config: SxxwThemeConfig): void {
    this.checkAlive();
    // Even choosing the same value is a new intent and invalidates a slow restore.
    this.revision++;
    this.current = config;
    this.enqueueSave(encodeSxxwTheme(config));
    this.notify();
  }

  setMode(mode: SxxwThemeMode): void { this.setConfig(this.current.withMode(mode)); }
  reset(): void { this.setConfig(this.initial); }

  setSystemAppearance(appearance: SxxwAppearance): void {
    this.checkAlive();
    new SxxwTheme(this.current, appearance);
    if (this.system === appearance) { return; }
    this.system = appearance;
    // System appearance is not a user preference and is never persisted as one.
    if (this.current.mode === SxxwThemeMode.System) { this.notify(); }
  }

  async restore(): Promise<boolean> {
    this.checkAlive();
    const store: SxxwThemeStorage | undefined = this.storage;
    if (store === undefined) { return false; }
    const request: number = ++this.restoreSequence;
    const revision: number = this.revision;
    let encoded: string | undefined;
    try {
      await this.writeTail;
      if (this.disposed || request !== this.restoreSequence || revision !== this.revision) { return false; }
      encoded = await store.load();
      if (this.disposed || request !== this.restoreSequence || revision !== this.revision) { return false; }
      if (encoded === undefined) { return false; }
      const config: SxxwThemeConfig = decodeSxxwTheme(encoded);
      this.current = config;
      this.revision++;
      this.lastStorageError = undefined;
      this.notify();
      return true;
    } catch (error) {
      if (this.disposed || request !== this.restoreSequence || revision !== this.revision) { return false; }
      this.reportStorageError(error as Error);
      throw error as Error;
    }
  }

  /** Wait for accepted writes, including after dispose; a failed latest write is observable. */
  async flush(): Promise<void> {
    await this.writeTail;
    if (this.lastStorageError !== undefined) { throw this.lastStorageError; }
  }

  dispose(): void {
    if (this.disposed) { return; }
    this.disposed = true;
    this.restoreSequence++;
    this.listeners.clear();
    // Already accepted writes continue. No further UI notification is emitted.
  }

  private enqueueSave(encoded: string): void {
    const store: SxxwThemeStorage | undefined = this.storage;
    if (store === undefined) { return; }
    this.writeTail = this.writeTail.then(async (): Promise<void> => {
      try {
        await store.save(encoded);
        const hadError: boolean = this.lastStorageError !== undefined;
        this.lastStorageError = undefined;
        if (hadError) { this.notify(); }
      } catch (error) {
        this.reportStorageError(error as Error);
      }
    });
  }

  private reportStorageError(error: Error): void {
    this.lastStorageError = error;
    if (this.disposed) { return; }
    this.notify();
    if (this.onStorageError !== undefined) {
      try { this.onStorageError(error); } catch (_) { /* Observer failures do not poison the write queue. */ }
    }
  }

  private notify(): void {
    if (this.disposed) { return; }
    // A removed subscriber is not called again, and one observer cannot block another.
    const snapshot: SxxwThemeListener[] = Array.from(this.listeners);
    for (const listener of snapshot) {
      if (this.listeners.has(listener) && !this.disposed) {
        try { listener(); } catch (_) { /* Theme state remains committed. */ }
      }
    }
  }

  private checkAlive(): void {
    if (this.disposed) { throw new Error('Theme controller has been disposed'); }
  }
}
