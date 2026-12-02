import { SxxwColorToken, SxxwTheme } from '@sxxw/theme';

@Component
export struct ElementsPreviewCard {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop caption: string = '';
  @BuilderParam content: () => void = this.empty;
  @Builder private empty() { Column() {} }
  build() {
    Column() {
      Column({ space: 12 }) { this.content() }.alignItems(HorizontalAlign.Start)
        .padding({ top: 24, bottom: 24, left: 20, right: 20 }).width('100%')
        .backgroundColor(this.theme.color(SxxwColorToken.backgroundWidget).toRGBA())
      Text(this.caption).fontSize(12).lineHeight(18).width('100%')
        .fontColor(this.theme.color(SxxwColorToken.contentSecondary).toRGBA())
        .padding({ top: 10, bottom: 10, left: 16, right: 16 })
        .backgroundColor(this.theme.color(SxxwColorToken.backgroundPage).toRGBA())
        .border({ width: { top: 1 }, color: this.theme.color(SxxwColorToken.borderPrimary).toRGBA() })
    }.width('100%').borderRadius(8).clip(true)
      .border({ width: 1, color: this.theme.color(SxxwColorToken.borderPrimary).toRGBA() })
  }
}
