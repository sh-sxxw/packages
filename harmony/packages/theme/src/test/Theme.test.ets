import { describe, it, expect } from '@ohos/hypium';
import { SxxwColorToken } from '../main/ets/generated/TokenData';
import { SxxwColor } from '../main/ets/ThemeColor';
import { SxxwThemeConfig, SxxwThemeMode, SxxwThemeOverrides } from '../main/ets/ThemeConfig';
import { SxxwTheme } from '../main/ets/Theme';
import { SxxwThemeController } from '../main/ets/ThemeController';

export default function themeTests(): void {
  describe('SxxwTheme', () => {
    it('darkAlphaIsNotQuantized', 0, () => {
      const theme: SxxwTheme = new SxxwTheme(new SxxwThemeConfig(SxxwThemeMode.Dark));
      expect(theme.color(SxxwColorToken.brandDefaultOpacity).alpha).assertEqual(0.14);
      expect(theme.colorTokens().length).assertEqual(66);
      expect(theme.componentColorTokens().length).assertEqual(112);
    });
    it('brandReferenceRecomputes', 0, () => {
      const overrides: SxxwThemeOverrides = new SxxwThemeOverrides()
        .withColor(SxxwColorToken.brandDefault, new SxxwColor(1, 2, 3));
      const theme: SxxwTheme = new SxxwTheme(new SxxwThemeConfig(SxxwThemeMode.Dark, overrides));
      expect(theme.color(SxxwColorToken.brandDefaultOpacity).toRGBA()).assertEqual('rgba(1,2,3,0.14)');
    });
    it('invalidScalarRejected', 0, () => {
      let rejected: boolean = false;
      try { new SxxwThemeOverrides().withScalar('font.size.s12', 0); } catch (_) { rejected = true; }
      expect(rejected).assertTrue();
    });
    it('disposeRejectsMutation', 0, () => {
      const controller: SxxwThemeController = new SxxwThemeController();
      controller.dispose();
      let rejected: boolean = false;
      try { controller.setMode(SxxwThemeMode.Dark); } catch (_) { rejected = true; }
      expect(rejected).assertTrue();
    });
  });
}
