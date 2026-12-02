import { uiMaterial } from '@kit.ArkUI';
import { SxxwAppearance, SxxwColorToken, SxxwThemeConfig, SxxwThemeContent, SxxwThemeController, SxxwThemeMode, SxxwThemeScope } from '@sxxw/theme';

/** The cached page observes the host controller inside its own theme scope. */
@Component
struct NativeGlassPage {
  controller: SxxwThemeController | undefined = undefined;
  @Prop pageIndex: number = 0;
  @Prop pageName: string = '';
  private requireController(): SxxwThemeController {
    const controller: SxxwThemeController | undefined = this.controller;
    if (controller === undefined) { throw new Error('Inject the host theme controller'); }
    return controller;
  }
  private cardKeys(appearance: SxxwAppearance): string[] {
    return [1, 2, 3, 4, 5, 6, 7, 8].map((item: number): string => String(appearance) + ':' + item);
  }
  @LocalBuilder private content($$: SxxwThemeContent) {
    Scroll() {
      Column({ space: 16 }) {
        Text(this.pageName).fontSize(28).fontWeight(FontWeight.Medium).width('100%')
          .fontColor($$.theme.color(SxxwColorToken.contentPrimary).toRGBA()).id('native-glass-title-' + this.pageIndex)
        Text('系统 Tabs 的原生浮动材质；独立兼容底栏在 Elements 示例中。').fontSize(14).lineHeight(22).width('100%')
          .fontColor($$.theme.color(SxxwColorToken.contentSecondary).toRGBA())
        // These cards contain display-only text. Rebuild their paint on a mode
        // change while keeping this page and the outer Scroll identity stable.
        ForEach(this.cardKeys($$.theme.appearance), (_key: string, index: number) => {
          Column({ space: 8 }) {
            Text('内容示例 ' + (index + 1)).fontSize(20).fontWeight(FontWeight.Medium)
              .fontColor($$.theme.color(SxxwColorToken.contentPrimary).toRGBA())
            Text('滚动背景，观察系统材质与底部选项。').fontSize(14)
              .fontColor($$.theme.color(SxxwColorToken.contentSecondary).toRGBA())
          }.width('100%').height(140).justifyContent(FlexAlign.Center).borderRadius(20)
            .backgroundColor($$.theme.color((index + 1) % 3 === 0 ? SxxwColorToken.brandDefaultOpacity : (index + 1) % 3 === 1 ? SxxwColorToken.upPositiveOpacity : SxxwColorToken.warningDefaultOpacity).toRGBA())
        }, (key: string): string => key)
      }.width('100%').padding({ left: 20, right: 20, top: 24, bottom: 104 })
    }.width('100%').height('100%').id('native-glass-background-' + this.pageIndex)
  }
  build() {
    Column() {
      SxxwThemeScope({ controller: this.requireController(), content: this.content })
    }.width('100%').height('100%')
  }
}

/** Explicit API26 native-shell comparison; default catalog/HAR remain API12. */
@Entry
@Component
struct NativeGlass {
  private controller: SxxwThemeController = new SxxwThemeController(new SxxwThemeConfig(SxxwThemeMode.Light));
  @State private selected: number = 0;
  @State private floating: boolean = true;
  private labels: string[] = ['发现', '动态', '我的'];
  aboutToDisappear(): void { this.controller.dispose(); }
  private icon(index: number): Resource {
    return index === 0 ? $r('app.media.discover') : index === 1 ? $r('app.media.updates') : $r('app.media.profile');
  }
  @Builder private content($$: SxxwThemeContent) {
    Column() {
      Row({ space: 12 }) {
        Text('原生玻璃底栏').fontSize(20).fontWeight(FontWeight.Medium).layoutWeight(1)
        Button($$.theme.appearance === SxxwAppearance.Dark ? '浅色' : '深色')
          .onClick((): void => { this.controller.setMode($$.theme.appearance === SxxwAppearance.Dark ? SxxwThemeMode.Light : SxxwThemeMode.Dark); }).id('native-glass-theme')
      }.width('100%').height(56).padding({ left: 20, right: 20 })
      Row({ space: 12 }) {
        Text('使用系统浮动底栏').fontSize(14)
        Toggle({ type: ToggleType.Switch, isOn: this.floating }).onChange((value: boolean): void => { this.floating = value; }).id('native-glass-floating')
      }.width('100%').padding({ left: 20, right: 20 })
      Tabs({ barPosition: BarPosition.End, index: this.selected }) {
        ForEach([0, 1, 2], (index: number) => {
          TabContent() { NativeGlassPage({ controller: this.controller, pageIndex: index, pageName: this.labels[index] }) }
            .tabBar(BottomTabBarStyle.of(this.icon(index), this.labels[index])
              .labelStyle({ selectedColor: $$.theme.color(SxxwColorToken.brandDefault).toRGBA(), unselectedColor: $$.theme.color(SxxwColorToken.contentPrimary).toRGBA(),
                font: { size: 11, weight: this.selected === index ? 600 : 500 } })
              .iconStyle({ selectedColor: $$.theme.color(SxxwColorToken.brandDefault).toRGBA(), unselectedColor: $$.theme.color(SxxwColorToken.contentPrimary).toRGBA() }))
        }, (index: number): string => String(index))
      }.layoutWeight(1).width('100%').barHeight(64).animationDuration(0).barOverlap(true).vertical(false)
        .barFloatingStyle(this.floating ? { barSideMargin: 20, barBottomMargin: 20,
          systemMaterial: new uiMaterial.ImmersiveMaterial({ style: uiMaterial.ImmersiveStyle.THIN, interactive: true }) } : undefined)
        .onChange((index: number): void => { this.selected = index; }).id('native-glass-tabs')
      Text('当前：' + this.labels[this.selected]).fontSize(12).id('native-glass-status')
    }.width('100%').height('100%').backgroundColor($$.theme.color(SxxwColorToken.backgroundPage).toRGBA())
  }
  build() {
    Column() {
      SxxwThemeScope({ controller: this.controller, content: ($$: SxxwThemeContent): void => { this.content($$); } })
    }.width('100%').height('100%')
  }
}
