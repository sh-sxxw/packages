import {
  SxxwColor, SxxwColorToken, SxxwComponentColorToken,
  SxxwThemeConfig, SxxwThemeController, SxxwThemeMode, SxxwThemeOverrides,
  SxxwThemeContent, SxxwThemeScope, SxxwTypography, SxxwTypographyRole
} from '@sxxw/theme';

@Entry
@Component
struct Index {
  private controller: SxxwThemeController = new SxxwThemeController();
  private independent: SxxwThemeController = new SxxwThemeController(new SxxwThemeConfig(SxxwThemeMode.Dark));
  @State private inputValue: string = '';
  @State private localInputValue: string = '';
  @State private localOverrides: SxxwThemeOverrides = new SxxwThemeOverrides()
    .withColor(SxxwColorToken.brandDefault, new SxxwColor(32, 111, 92));
  @State private isSwitchOn: boolean = true;
  @State private sliderValue: number = 40;
  @State private showTables: boolean = false;

  aboutToDisappear(): void {
    this.controller.dispose();
    this.independent.dispose();
  }

  @Builder
  private independentPreview($$: SxxwThemeContent) {
    Column({ space: 8 }) {
      Text('独立作用域 · 固定深色').fontSize('16fp')
      Text('主主题切换不会改变这个作用域。').fontSize('14fp')
    }
    .padding($$.theme.scalar('spacing.base'))
    .backgroundColor($$.theme.color(SxxwColorToken.backgroundCard).toRGBA())
    .borderRadius($$.theme.scalar('radius.card'))
    .width('100%')
  }

  @Builder
  private localPreview($$: SxxwThemeContent) {
    Column({ space: $$.theme.scalar('spacing.itemGap') }) {
      Text('局部主题').fontSize('16fp')
      TextInput({ text: this.localInputValue, placeholder: '切换局部品牌色后保留输入' })
        .id('local-theme-input')
        .onChange((value: string) => { this.localInputValue = value; })
      Button('应用局部品牌色').id('local-theme-brand')
        .onClick(() => {
          this.localOverrides = this.localOverrides.withColor(SxxwColorToken.brandDefault, new SxxwColor(32, 111, 92));
        })
      Button('继承上层品牌色').id('local-theme-inherit')
        .onClick(() => { this.localOverrides = this.localOverrides.withoutColor(SxxwColorToken.brandDefault); })
    }
    .alignItems(HorizontalAlign.Start)
    .padding($$.theme.scalar('spacing.base'))
    .backgroundColor($$.theme.color(SxxwColorToken.backgroundCard).toRGBA())
    .borderRadius($$.theme.scalar('radius.card'))
    .width('100%')
  }

  @Builder
  private catalog($$: SxxwThemeContent) {
    Scroll() {
      Column({ space: $$.theme.scalar('spacing.base') }) {
        Button('Elements 通用控件').id('open-elements')
          .onClick((): void => { this.getUIContext().getRouter().pushUrl({ url: 'pages/Elements' }); })
        Text('SXXW Theme').fontSize('32fp').fontWeight(FontWeight.Medium)
        Text('同一套设计值，原生 ArkUI 呈现。').fontSize('16fp')
          .fontColor($$.theme.color(SxxwColorToken.contentSecondary).toRGBA())
        Text(`mode=${$$.theme.config.mode} / appearance=${$$.theme.appearance}`)
          .fontSize('14fp').id('theme-mode-label')
        Flex({ wrap: FlexWrap.Wrap }) {
          Button('跟随系统').id('mode-system')
            .fontColor($$.theme.color(SxxwColorToken.contentInverse).toRGBA())
            .onClick(() => this.controller.setMode(SxxwThemeMode.System))
          Button('浅色').id('mode-light')
            .fontColor($$.theme.color(SxxwColorToken.contentInverse).toRGBA())
            .onClick(() => this.controller.setMode(SxxwThemeMode.Light))
          Button('深色').id('mode-dark')
            .fontColor($$.theme.color(SxxwColorToken.contentInverse).toRGBA())
            .onClick(() => this.controller.setMode(SxxwThemeMode.Dark))
        }
        Column({ space: $$.theme.scalar('spacing.itemGap') }) {
          Text('原生控件与输入保留').fontSize('20fp').fontWeight(FontWeight.Medium)
          TextInput({ text: this.inputValue, placeholder: '切换主题后保留文字与焦点' })
            .id('preview-input')
            .fontSize(new SxxwTypography($$.theme, SxxwTypographyRole.BodyMedium).sizeFp)
            .backgroundColor($$.theme.color(SxxwColorToken.backgroundInput).toRGBA())
            .borderRadius($$.theme.scalar('radius.input'))
            .onChange((value: string) => { this.inputValue = value; })
          Row({ space: 12 }) {
            Text('示例开关').fontSize('16fp')
            Toggle({ type: ToggleType.Switch, isOn: this.isSwitchOn }).id('preview-toggle')
              .onChange((value: boolean) => { this.isSwitchOn = value; })
          }
          Slider({ value: this.sliderValue, min: 0, max: 100 }).id('preview-slider')
            .onChange((value: number) => { this.sliderValue = value; })
          Button('品牌色覆盖').id('brand-override')
            .fontColor($$.theme.color(SxxwColorToken.contentInverse).toRGBA())
            .onClick(() => {
              const overrides = this.controller.config.overrides.withColor(
                SxxwColorToken.brandDefault, new SxxwColor(127, 86, 217));
              this.controller.setConfig(this.controller.config.withOverrides(overrides));
            })
          Button('恢复初始主题').id('theme-reset')
            .fontColor($$.theme.color(SxxwColorToken.contentInverse).toRGBA())
            .onClick(() => this.controller.reset())
        }
        .padding($$.theme.scalar('spacing.base'))
        .borderRadius($$.theme.scalar('radius.card'))
        .backgroundColor($$.theme.color(SxxwColorToken.backgroundCard).toRGBA())
        .width('100%')
        SxxwThemeScope({
          parentTheme: $$.theme,
          localOverrides: this.localOverrides,
          content: ($$: SxxwThemeContent) => { this.localPreview($$); }
        })
        SxxwThemeScope({
          controller: this.independent,
          content: ($$: SxxwThemeContent) => { this.independentPreview($$); }
        })
        Text('基础颜色 · 66').fontSize('20fp').fontWeight(FontWeight.Medium)
        ForEach($$.theme.colorTokens(), (token: SxxwColorToken) => {
          Row({ space: 12 }) {
            Blank().width(32).height(32).backgroundColor($$.theme.color(token).toRGBA())
              .borderRadius(4).border({ width: 1, color: $$.theme.color(SxxwColorToken.borderPrimary).toRGBA() })
            Column({ space: 2 }) {
              Text(token).fontSize('14fp')
              Text($$.theme.color(token).toRGBA()).fontSize('12fp')
                .fontColor($$.theme.color(SxxwColorToken.contentSecondary).toRGBA())
            }.alignItems(HorizontalAlign.Start)
          }.width('100%')
        }, (token: SxxwColorToken) => token)
        Button(this.showTables ? '收起角色与基础参数' : '查看角色与基础参数')
          .fontColor($$.theme.color(SxxwColorToken.contentInverse).toRGBA())
          .onClick(() => { this.showTables = !this.showTables; })
        if (this.showTables) {
          Text('组件颜色 · 112').fontSize('20fp')
          ForEach($$.theme.componentColorTokens(), (token: SxxwComponentColorToken) => {
            Text(`${token}: ${$$.theme.componentColor(token).toRGBA()}`).fontSize('12fp')
          }, (token: SxxwComponentColorToken) => token)
          Text('通用语义 · 27').fontSize('20fp')
          ForEach($$.theme.semanticColorTokens(), (token: string) => {
            Text(`${token}: ${$$.theme.semanticColor(token).toRGBA()}`).fontSize('12fp')
          }, (token: string) => token)
          Text('排版、间距、圆角与动效').fontSize('20fp')
          ForEach($$.theme.scalarTokens(), (token: string) => {
            Text(`${token}: ${$$.theme.scalar(token)}`).fontSize('12fp')
          }, (token: string) => token)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .padding($$.theme.scalar('spacing.pageHorizontal'))
      .width('100%')
    }
    .backgroundColor($$.theme.color(SxxwColorToken.backgroundPage).toRGBA())
    .width('100%').height('100%')
  }

  build() {
    Column() {
      SxxwThemeScope({
        controller: this.controller,
        // BuilderParam invokes a bare method with the receiving component as `this`.
        // Keep the catalog's input state and nested controller owned by this page.
        content: ($$: SxxwThemeContent) => { this.catalog($$); }
      })
        .height('100%')
    }.width('100%').height('100%')
  }
}
