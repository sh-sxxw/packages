import { UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

export default class ThemeCatalogAbility extends UIAbility {
  private initialPage: string = 'pages/Index';
  onCreate(want: Want): void {
    if (want.parameters !== undefined && want.parameters['example'] === 'elements-p1') { this.initialPage = 'pages/ElementsP1'; }
  }
  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent(this.initialPage);
  }
}
