import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@ohos.UiTest';

/** Run against the installed, foreground catalog; this is not a recorded pass. */
export default function themeCatalogTests(): void {
  describe('ThemeCatalog', () => {
    it('modeSwitchPreservesInput', 0, async () => {
      const driver: Driver = Driver.create();
      const input = await driver.findComponent(ON.id('preview-input'));
      await input.inputText('中文主题保留123');
      await (await driver.findComponent(ON.id('mode-dark'))).click();
      await driver.waitForComponent(ON.text('mode=dark / appearance=dark'), 3000);
      const status = await driver.findComponent(ON.id('theme-mode-label'));
      expect(await status.getText()).assertEqual('mode=dark / appearance=dark');
      expect(await (await driver.findComponent(ON.id('preview-input'))).getText()).assertEqual('中文主题保留123');
      await (await driver.findComponent(ON.id('mode-light'))).click();
      await driver.waitForComponent(ON.text('mode=light / appearance=light'), 3000);
      expect(await (await driver.findComponent(ON.id('theme-mode-label'))).getText())
        .assertEqual('mode=light / appearance=light');
      expect(await (await driver.findComponent(ON.id('preview-input'))).getText()).assertEqual('中文主题保留123');
      await (await driver.findComponent(ON.id('mode-system'))).click();
      const systemMode: string = await (await driver.findComponent(ON.id('theme-mode-label'))).getText();
      expect(systemMode === 'mode=system / appearance=light' ||
        systemMode === 'mode=system / appearance=dark').assertTrue();
      expect(await (await driver.findComponent(ON.id('preview-input'))).getText()).assertEqual('中文主题保留123');
    });
  });
}
