import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@ohos.UiTest';

/** Run against the installed, foreground catalog; this is not a recorded pass. */
export default function themeCatalogTests(): void {
  describe('ThemeCatalog', () => {
    it('modeSwitchPreservesInput', 0, async () => {
      const driver: Driver = Driver.create();
      const input = await driver.findComponent(ON.id('preview-input'));
      await input.inputText('theme survives');
      await (await driver.findComponent(ON.id('mode-dark'))).click();
      await driver.waitForComponent(ON.text('mode=dark / appearance=dark'), 3000);
      const status = await driver.findComponent(ON.id('theme-mode-label'));
      expect(await status.getText()).assertEqual('mode=dark / appearance=dark');
      expect(await (await driver.findComponent(ON.id('preview-input'))).getText()).assertEqual('theme survives');
      await (await driver.findComponent(ON.id('mode-light'))).click();
      await driver.waitForComponent(ON.text('mode=light / appearance=light'), 3000);
      expect(await (await driver.findComponent(ON.id('theme-mode-label'))).getText())
        .assertEqual('mode=light / appearance=light');
    });
  });
}
