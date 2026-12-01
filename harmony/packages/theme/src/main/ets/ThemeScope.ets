import { AbilityConstant, common, Configuration, ConfigurationConstant, EnvironmentCallback } from '@kit.AbilityKit';
import { Theme } from '@kit.ArkUI';
import { SxxwAppearance, SxxwThemeMode } from './ThemeConfig';
import { SxxwThemeController } from './ThemeController';
import { SxxwNativeTheme } from './NativeTheme';
import { SxxwTheme } from './Theme';

/** One object argument preserves ArkUI BuilderParam's reactive reference semantics. */
export interface SxxwThemeContent {
  theme: SxxwTheme;
}

/**
 * The host owns the controller. Reuse its identity for this component's lifetime.
 * Pass the resolved theme to children explicitly; no AppStorage/global singleton is used.
 */
@Component
export struct SxxwThemeScope {
  controller: SxxwThemeController | undefined = undefined;
  @BuilderParam content: ($$: SxxwThemeContent) => void = this.emptyContent;
  @State private resolved: SxxwTheme = new SxxwTheme();
  private unsubscribe: (() => void) | undefined = undefined;
  private applicationContext: common.ApplicationContext | undefined = undefined;
  private environmentId: number = -1;
  private active: boolean = false;

  @Builder
  private emptyContent(_values: SxxwThemeContent) { Column() {} }

  aboutToAppear(): void {
    const controller: SxxwThemeController = this.requireController();
    this.active = true;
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
    if (this.active && controller !== undefined && !controller.isDisposed) {
      this.readHostAppearance();
      this.refreshResolved();
    }
  }

  private refreshResolved(): void {
    const controller: SxxwThemeController | undefined = this.controller;
    if (!this.active || controller === undefined || controller.isDisposed) { return; }
    const next: SxxwTheme = controller.theme;
    // The getter makes a new value object. Updating State for an identical theme
    // would rebuild WithTheme and can re-enter the theme lifecycle callback.
    if (this.resolved.config !== next.config || this.resolved.appearance !== next.appearance) {
      this.resolved = next;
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
