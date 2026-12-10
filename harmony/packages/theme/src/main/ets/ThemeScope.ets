import { AbilityConstant, common, Configuration, ConfigurationConstant, EnvironmentCallback } from '@kit.AbilityKit';
import { Theme } from '@kit.ArkUI';
import { SxxwAppearance, SxxwThemeMode, SxxwThemeOverrides } from './ThemeConfig';
import { SxxwThemeController } from './ThemeController';
import { SxxwNativeTheme } from './NativeTheme';
import { SxxwTheme } from './Theme';

/** One object argument preserves ArkUI BuilderParam's reactive reference semantics. */
export interface SxxwThemeContent {
  theme: SxxwTheme;
}

/**
 * The root host owns the controller. Keep its identity stable for this component's lifetime.
 * A nested scope receives the nearest parent's resolved theme instead of observing the controller.
 */
@Component
export struct SxxwThemeScope {
  controller: SxxwThemeController | undefined = undefined;
  @Prop @Watch('scheduleRefresh') parentTheme: SxxwTheme | undefined = undefined;
  @Prop @Watch('scheduleRefresh') localOverrides: SxxwThemeOverrides | undefined = undefined;
  onResolutionError: ((error: Error) => void) | undefined = undefined;
  @BuilderParam content: ($$: SxxwThemeContent) => void = this.emptyContent;
  @State private resolved: SxxwTheme = new SxxwTheme();
  private previousBase: SxxwTheme | undefined = undefined;
  private previousOverrides: SxxwThemeOverrides | undefined = undefined;
  private pendingRefresh: (() => void) | undefined = undefined;
  private unsubscribe: (() => void) | undefined = undefined;
  private applicationContext: common.ApplicationContext | undefined = undefined;
  private environmentId: number = -1;
  private active: boolean = false;

  @Builder
  private emptyContent(_values: SxxwThemeContent) { Column() {} }

  aboutToAppear(): void {
    this.active = true;
    if (this.parentTheme !== undefined) {
      this.refreshResolved();
      return;
    }
    const controller: SxxwThemeController = this.requireController();
    this.unsubscribe = controller.subscribe(() => { this.refreshResolved(); });
    const context = this.getUIContext().getHostContext();
    if (context !== undefined) {
      const abilityContext: common.UIAbilityContext = context as common.UIAbilityContext;
      if (abilityContext.config !== undefined) { this.readSystemAppearance(abilityContext.config); }
      const applicationContext: common.ApplicationContext = context.getApplicationContext();
      this.applicationContext = applicationContext;
      const callback: EnvironmentCallback = {
        onConfigurationUpdated: (configuration: Configuration): void => {
          if (this.active) { this.readHostAppearance(configuration); }
        },
        onMemoryLevel: (_level: AbilityConstant.MemoryLevel): void => {}
      };
      this.environmentId = applicationContext.on('environment', callback);
    }
    this.refreshResolved();
  }

  aboutToDisappear(): void {
    this.active = false;
    this.pendingRefresh = undefined;
    if (this.unsubscribe !== undefined) { this.unsubscribe(); this.unsubscribe = undefined; }
    if (this.applicationContext !== undefined && this.environmentId >= 0) {
      this.applicationContext.off('environment', this.environmentId).catch(() => {});
    }
    this.applicationContext = undefined;
    this.environmentId = -1;
    // The injected controller is not disposed here; its owner may still use it elsewhere.
  }

  onWillApplyTheme(_theme: Theme): void {
    // Read the host configuration, not the local WithTheme's forced appearance.
    // Theme only exposes colors in API 12 and cannot identify the system color mode.
    const controller: SxxwThemeController | undefined = this.controller;
    if (this.active && this.parentTheme === undefined && controller !== undefined && !controller.isDisposed) {
      this.readHostAppearance();
      this.refreshResolved();
    }
  }

  private scheduleRefresh(): void {
    if (!this.active || this.pendingRefresh !== undefined) { return; }
    // ArkUI updates each @Prop separately. Validate after both watches have run.
    const refresh: () => void = (): void => {
      if (this.pendingRefresh !== refresh) { return; }
      this.pendingRefresh = undefined;
      this.refreshResolved();
    };
    this.pendingRefresh = refresh;
    Promise.resolve().then(refresh);
  }

  private refreshResolved(): void {
    if (!this.active) { return; }
    let base: SxxwTheme | undefined = this.parentTheme;
    const controller: SxxwThemeController | undefined = this.controller;
    if (base === undefined && controller !== undefined && !controller.isDisposed) { base = controller.theme; }
    if (base === undefined) { return; }
    const previous: SxxwTheme | undefined = this.previousBase;
    const local: SxxwThemeOverrides | undefined = this.localOverrides;
    // WithTheme can re-enter onWillApplyTheme after a state change.
    if (previous !== undefined && previous.config === base.config && previous.appearance === base.appearance &&
      this.previousOverrides === local) { return; }
    this.previousBase = base;
    this.previousOverrides = local;
    try {
      this.resolved = local === undefined ? base : base.withLocalOverrides(local);
    } catch (error) {
      // Keep the last valid style. Before the first successful merge, inherit the parent.
      if (previous === undefined) { this.resolved = base; }
      try { this.onResolutionError?.(error as Error); } catch (_) { /* A host error cannot interrupt later refreshes. */ }
    }
  }

  private readHostAppearance(fallback?: Configuration): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
    if (context !== undefined && context.config !== undefined) {
      this.readSystemAppearance(context.config);
    } else if (fallback !== undefined) {
      this.readSystemAppearance(fallback);
    }
  }

  private readSystemAppearance(configuration: Configuration): void {
    const controller: SxxwThemeController = this.requireController();
    if (controller.isDisposed) { return; }
    if (configuration.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK) {
      controller.setSystemAppearance(SxxwAppearance.Dark);
    } else if (configuration.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT) {
      controller.setSystemAppearance(SxxwAppearance.Light);
    }
  }

  private requireController(): SxxwThemeController {
    const controller: SxxwThemeController | undefined = this.controller;
    if (controller === undefined) { throw new Error('Inject a host-owned SxxwThemeController'); }
    return controller;
  }

  private colorMode(): ThemeColorMode {
    if (this.resolved.config.mode === SxxwThemeMode.Dark) { return ThemeColorMode.DARK; }
    if (this.resolved.config.mode === SxxwThemeMode.Light) { return ThemeColorMode.LIGHT; }
    return ThemeColorMode.SYSTEM;
  }

  build() {
    WithTheme({ theme: new SxxwNativeTheme(this.resolved), colorMode: this.colorMode() }) {
      // The literal lets ArkUI create a reactive builder parameter proxy. Passing
      // the theme class directly would freeze content at its initial value.
      Column() { this.content({ theme: this.resolved }) }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
    }
  }
}
