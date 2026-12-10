import test from 'node:test';
import assert from 'node:assert/strict';
import { SxxwColor } from './ThemeColor.ts';
import { SxxwColorToken as Color, SxxwComponentColorToken as Component, SxxwTokenData } from './generated/TokenData.ts';
import { SxxwAppearance as Appearance, SxxwThemeMode as Mode, SxxwThemeConfig as Config,
  SxxwThemeOverrides as Overrides } from './ThemeConfig.ts';
import { SxxwTheme as Theme, SxxwBreakpoint as Breakpoint } from './Theme.ts';
import { SxxwThemeController as Controller } from './ThemeController.ts';
import { SxxwThemeScope as Scope } from './ThemeScope.ts';
import { SxxwNativeColors as NativeColors } from './NativeTheme.ts';
import { encodeSxxwTheme as encode, decodeSxxwTheme as decode } from './ThemePersistence.ts';
import { SxxwTypography as Typography, SxxwTypographyRole as TypographyRole,
  SxxwMotionCurve as MotionCurve, SxxwMotionCurveRole as MotionRole } from './ThemeFoundations.ts';

const turn = () => new Promise(resolve => setImmediate(resolve));
const deferred = () => {
  let resolve;
  const promise = new Promise(r => { resolve = r; });
  return { promise, resolve };
};

test('native colored-background text uses the shared inverse foreground in both appearances', () => {
  for (const mode of [Mode.Light, Mode.Dark]) {
    const theme = new Theme(new Config(mode));
    const colors = new NativeColors(theme);
    assert.equal(colors.fontOnPrimary, theme.color(Color.contentInverse).toRGBA());
    assert.equal(colors.fontOnSecondary, colors.fontOnPrimary);
    assert.equal(colors.fontOnTertiary, colors.fontOnPrimary);
    assert.equal(colors.fontOnFourth, colors.fontOnPrimary);
    assert.equal(colors.compBackgroundEmphasize, theme.color(Color.brandDefault).toRGBA());
  }
  const inverse = new SxxwColor(1, 2, 3, 0.75);
  const theme = new Theme(new Config(Mode.Light, new Overrides().withColor(Color.contentInverse, inverse)));
  assert.equal(new NativeColors(theme).fontOnPrimary, inverse.toRGBA());
});

test('all 410 light/dark colors and all foundations resolve without an extra palette', () => {
  for (const mode of [Mode.Light, Mode.Dark]) {
    const theme = new Theme(new Config(mode));
    assert.equal(theme.colorTokens().length, 66);
    assert.equal(theme.componentColorTokens().length, 112);
    assert.equal(theme.semanticColorTokens().length, 27);
    assert.equal(theme.scalarTokens().length, 133);
    for (const token of theme.colorTokens()) {
      assert.match(theme.color(token).toRGBA(), /^rgba\(/);
      assert.match(theme.cssName(token), /^--/);
    }
    for (const token of theme.componentColorTokens()) assert.ok(theme.componentColor(token) instanceof SxxwColor);
    for (const token of theme.semanticColorTokens()) assert.ok(theme.semanticColor(token) instanceof SxxwColor);
    for (const token of theme.scalarTokens()) assert.ok(Number.isFinite(theme.scalar(token)));
  }
  assert.equal(new Theme(new Config(Mode.Dark)).color(Color.backgroundPage).toRGBA(), 'rgba(8,8,11,1)');
  assert.equal(new Theme(new Config(Mode.Light)).color(Color.backgroundPage).toRGBA(), 'rgba(244,245,248,1)');
});

test('RGBA alpha stays exact; RRGGBBAA literals use the trailing alpha channel', () => {
  assert.equal(new Theme(new Config(Mode.Dark)).color(Color.brandDefaultOpacity).alpha, 0.14);
  assert.equal(new Theme(new Config(Mode.Light)).color(Color.brandDefaultOpacity).alpha, 0.18);
  assert.equal(new SxxwColor(1, 2, 3, 0.14).toRGBA(), 'rgba(1,2,3,0.14)');
  assert.deepEqual(SxxwColor.fromHex('#12345680').channels(), [18, 52, 86, 128 / 255]);
  assert.throws(() => new SxxwColor(0, 0, 0, NaN));
  assert.throws(() => SxxwColor.fromHex('#12345'));
});

test('brand override recomputes derived alpha and references, with explicit overrides winning', () => {
  const brand = new SxxwColor(120, 40, 200, 0.7);
  const overrides = new Overrides().withColor(Color.brandDefault, brand);
  const theme = new Theme(new Config(Mode.Dark, overrides));
  assert.deepEqual(theme.color(Color.brandDefaultOpacity).channels(), [120, 40, 200, 0.14]);
  assert.deepEqual(theme.semanticColor('brand.normal').channels(), brand.channels());
  const role = [...SxxwTokenData.darkComponentColors].find(([, expression]) => expression === 'brandDefault')[0];
  assert.deepEqual(theme.componentColor(role).channels(), brand.channels());
  const explicit = overrides.withColor(Color.brandDefaultOpacity, new SxxwColor(1, 2, 3, 0.25));
  assert.deepEqual(new Theme(new Config(Mode.Dark, explicit)).color(Color.brandDefaultOpacity).channels(), [1, 2, 3, 0.25]);
  assert.deepEqual(theme.color(Color.brandDefaultDim).channels(), new Theme(new Config(Mode.Dark)).color(Color.brandDefaultDim).channels());
});

test('overrides and reset are immutable, per mode, and isolated from caller-owned maps', () => {
  const values = new Map([['dark|brandDefault', new SxxwColor(1, 2, 3)]]);
  const original = new Overrides(values).withScalar('spacing.itemGap', 11);
  values.clear();
  original.colorEntries().clear();
  assert.equal(new Theme(new Config(Mode.Dark, original)).color(Color.brandDefault).red, 1);
  assert.equal(new Theme(new Config(Mode.Light, original)).color(Color.brandDefault).red, 10);
  const changed = original.withoutColor(Color.brandDefault);
  assert.equal(new Theme(new Config(Mode.Dark, changed)).color(Color.brandDefault).red, 10);
  assert.equal(new Theme(new Config(Mode.Dark, original)).color(Color.brandDefault).red, 1);
  assert.equal(new Theme(new Config(Mode.Dark, original.resetColors())).scalar('spacing.itemGap'), 11);
  assert.equal(new Theme(new Config(Mode.Dark, original.resetScalars())).scalar('spacing.itemGap'), 8);
});

test('nested local overrides inherit live root changes without altering the controller or siblings', () => {
  const rootBrand = new SxxwColor(1, 2, 3);
  const localDarkBrand = new SxxwColor(4, 5, 6);
  const local = new Overrides().withColor(Color.brandDefault, localDarkBrand, Appearance.Dark)
    .withScalar('spacing.itemGap', 12);
  const nestedForeground = new SxxwColor(7, 8, 9);
  const nested = new Overrides().withColor(Color.contentInverse, nestedForeground)
    .withComponentColor(Component.buttonLoadingBackground, nestedForeground)
    .withSemanticColor('content.primary', nestedForeground)
    .withScalar('spacing.itemGap', 16);
  const controller = new Controller(new Config(Mode.System, new Overrides().withColor(Color.brandDefault, rootBrand)));

  const light = controller.theme.withLocalOverrides(local);
  assert.equal(light.color(Color.brandDefault).toRGBA(), rootBrand.toRGBA());
  controller.setSystemAppearance(Appearance.Dark);
  const dark = controller.theme.withLocalOverrides(local);
  const child = dark.withLocalOverrides(nested);
  assert.equal(child.appearance, Appearance.Dark);
  assert.equal(child.color(Color.brandDefaultOpacity).toRGBA(), 'rgba(4,5,6,0.14)');
  assert.equal(new NativeColors(child).brand, localDarkBrand.toRGBA());
  assert.equal(new NativeColors(child).fontOnPrimary, nestedForeground.toRGBA());
  assert.equal(child.componentColor(Component.buttonLoadingBackground).toRGBA(), nestedForeground.toRGBA());
  assert.equal(child.semanticColor('content.primary').toRGBA(), nestedForeground.toRGBA());
  assert.equal(child.scalar('spacing.itemGap'), 16);
  assert.equal(dark.scalar('spacing.itemGap'), 12);
  assert.equal(controller.theme.scalar('spacing.itemGap'), 8);
  assert.equal(controller.theme.color(Color.brandDefault).toRGBA(), rootBrand.toRGBA());

  controller.setConfig(controller.config.withOverrides(controller.config.overrides.withScalar('spacing.base', 24)));
  const updated = controller.theme.withLocalOverrides(local).withLocalOverrides(nested);
  assert.equal(updated.scalar('spacing.base'), 24);
  assert.equal(updated.scalar('spacing.itemGap'), 16);
  assert.equal(light.appearance, Appearance.Light);
  controller.dispose();
});

test('local composition validates combined breakpoints and preserves the base snapshot when it fails', () => {
  const parent = new Theme(new Config(Mode.Light, new Overrides().withScalar('breakpoint.mobile', 1000)));
  const local = new Overrides().withScalar('breakpoint.tablet', 900);
  assert.throws(() => parent.withLocalOverrides(local), /mobile < tablet < desktop/);
  assert.equal(parent.breakpoint(1000), Breakpoint.Mobile);
  assert.equal(parent.withLocalOverrides(local.withoutScalar('breakpoint.tablet')).breakpoint(1024), Breakpoint.Tablet);
});

test('scope resolves the final watched inputs and cancels pending changes on disappearance', async () => {
  const parent = mobile => new Theme(new Config(Mode.Light, new Overrides().withScalar('breakpoint.mobile', mobile)));
  const local = tablet => new Overrides().withScalar('breakpoint.tablet', tablet);
  const scope = new Scope();
  const errors = [];
  scope.parentTheme = parent(768);
  scope.localOverrides = local(900);
  scope.onResolutionError = error => {
    errors.push(error.message);
    scope.localOverrides = local(1150);
  };
  scope.aboutToAppear();
  assert.equal(scope.resolved.scalar('breakpoint.tablet'), 900);

  scope.parentTheme = parent(1000);
  scope.localOverrides = local(1100);
  await turn();
  assert.deepEqual(errors, []);
  assert.equal(scope.resolved.scalar('breakpoint.tablet'), 1100);

  scope.localOverrides = local(900);
  await turn();
  assert.equal(errors.length, 1);
  assert.equal(scope.resolved.scalar('breakpoint.tablet'), 1150);

  scope.localOverrides = local(900);
  scope.aboutToDisappear();
  await turn();
  assert.equal(errors.length, 1);
  assert.equal(scope.resolved.scalar('breakpoint.tablet'), 1150);
});

test('font foundations propagate to roles unless the role explicitly overrides them', () => {
  const baseline = new Theme(new Config(Mode.Light));
  const size = baseline.scalar('typography.bodyMedium.size');
  let overrides = new Overrides().withScalar(`font.size.s${size}`, 23)
    .withScalar('font.weight.body', 450).withScalar('font.lineHeight.tight', 1.2);
  const theme = new Theme(new Config(Mode.Light, overrides));
  assert.equal(theme.scalar('typography.bodyMedium.size'), 23);
  assert.equal(theme.scalar('typography.bodyMedium.weight'), 450);
  assert.equal(new Typography(theme, TypographyRole.BodyMedium).weight, 500);
  assert.equal(theme.scalar('typography.bodyMedium.lineHeight'), 1.2);
  overrides = overrides.withScalar('typography.bodyMedium.size', 29);
  assert.equal(new Theme(new Config(Mode.Light, overrides)).scalar('typography.bodyMedium.size'), 29);
});

test('scalar validation rejects invalid font/geometry/curve ranges and unordered breakpoints', () => {
  const invalid = [['font.size.s12', 0], ['font.lineHeight.tight', 0], ['font.weight.body', 99],
    ['font.weight.heading', 901], ['control.height', 0], ['radius.circle', 0.51],
    ['motion.curve.easeOut.x1', -0.1], ['motion.curve.easeOut.x2', 1.1],
    ['spacing.s4', -1], ['breakpoint.mobile', 1024], ['font.size.s14', Infinity]];
  for (const [key, value] of invalid) assert.throws(() => new Overrides().withScalar(key, value), key);
  const overshoot = new Overrides().withScalar('motion.curve.easeSpring.y1', -0.25);
  assert.equal(new MotionCurve(new Theme(new Config(Mode.Light, overshoot)), MotionRole.EaseSpring).y1, -0.25);
  const theme = new Theme();
  assert.equal(theme.breakpoint(768), Breakpoint.Mobile);
  assert.equal(theme.breakpoint(1024), Breakpoint.Tablet);
  assert.equal(theme.breakpoint(1280), Breakpoint.Desktop);
  assert.equal(theme.breakpoint(1281), Breakpoint.Wide);
  assert.equal(theme.circleRadius(48, 32), 16);
});

test('system mode updates only its instance; subscriptions are removable and disposal is final', () => {
  const a = new Controller();
  const b = new Controller(new Config(Mode.Light));
  let notifications = 0;
  const off = a.subscribe(() => { notifications++; });
  a.setSystemAppearance(Appearance.Dark);
  assert.equal(a.theme.appearance, Appearance.Dark);
  assert.equal(b.theme.appearance, Appearance.Light);
  a.setMode(Mode.Light);
  a.setSystemAppearance(Appearance.Light);
  assert.equal(notifications, 2);
  off();
  a.reset();
  assert.equal(notifications, 2);
  a.dispose(); a.dispose();
  assert.throws(() => a.setMode(Mode.Dark));
  b.dispose();
});

test('forced mode retains the host appearance for a later return to system mode', () => {
  const controller = new Controller(new Config(Mode.Light));
  controller.setSystemAppearance(Appearance.Dark);
  assert.equal(controller.theme.appearance, Appearance.Light);
  controller.setMode(Mode.System);
  assert.equal(controller.theme.appearance, Appearance.Dark);
  controller.setMode(Mode.Dark);
  controller.setSystemAppearance(Appearance.Light);
  assert.equal(controller.theme.appearance, Appearance.Dark);
  controller.setMode(Mode.System);
  assert.equal(controller.theme.appearance, Appearance.Light);
  controller.dispose();
});

test('persistence roundtrip retains exact alpha, scope overrides, and scalar inheritance', () => {
  const config = new Config(Mode.Dark, new Overrides()
    .withColor(Color.brandDefault, new SxxwColor(1, 2, 3, 0.14), Appearance.Dark)
    .withComponentColor(Component.buttonLoadingBackground, new SxxwColor(4, 5, 6, 0.18))
    .withSemanticColor('content.primary', new SxxwColor(7, 8, 9))
    .withScalar('font.size.s14', 21));
  const restored = decode(encode(config));
  const theme = new Theme(restored);
  assert.equal(theme.color(Color.brandDefault).alpha, 0.14);
  assert.equal(theme.componentColor(Component.buttonLoadingBackground).alpha, 0.18);
  assert.equal(theme.semanticColor('content.primary').red, 7);
  assert.equal(theme.scalar('font.size.s14'), 21);
  for (const payload of ['null', '{}', '{"version":99}', encode(config).replace('standard', 'missing')]) {
    assert.throws(() => decode(payload));
  }
});

test('slow restoration cannot overwrite a new user intent, even when the value is unchanged', async () => {
  const read = deferred();
  const writes = [];
  const controller = new Controller(new Config(Mode.Light), {
    load: () => read.promise, save: async value => { writes.push(value); }
  });
  const restored = controller.restore();
  await turn();
  controller.setMode(Mode.Light);
  read.resolve(encode(new Config(Mode.Dark)));
  assert.equal(await restored, false);
  assert.equal(controller.config.mode, Mode.Light);
  await controller.flush();
  assert.equal(writes.length, 1);
  controller.dispose();
});

test('FIFO writes preserve UI order, including reentrant subscriber changes', async () => {
  const gates = [deferred(), deferred()];
  const started = [];
  const stored = [];
  const controller = new Controller(new Config(), {
    load: async () => undefined,
    save: async value => {
      const index = started.length;
      started.push(decode(value).mode);
      await gates[index].promise;
      stored.push(decode(value).mode);
    }
  });
  let changed = false;
  controller.subscribe(() => {
    if (!changed) { changed = true; controller.setMode(Mode.Dark); }
  });
  controller.setMode(Mode.Light);
  assert.equal(controller.config.mode, Mode.Dark);
  await turn();
  assert.deepEqual(started, [Mode.Light]);
  gates[0].resolve(); await turn();
  assert.deepEqual(started, [Mode.Light, Mode.Dark]);
  gates[1].resolve(); await controller.flush();
  assert.deepEqual(stored, [Mode.Light, Mode.Dark]);
  controller.dispose();
});

test('a failed save stays observable without blocking later saves or reverting UI', async () => {
  let attempts = 0;
  let errors = 0;
  const controller = new Controller(new Config(), {
    load: async () => undefined,
    save: async () => { if (attempts++ === 0) throw new Error('offline'); }
  }, () => { errors++; });
  controller.setMode(Mode.Dark);
  await assert.rejects(controller.flush(), /offline/);
  assert.equal(controller.config.mode, Mode.Dark);
  assert.equal(errors, 1);
  controller.setMode(Mode.Light);
  await controller.flush();
  assert.equal(attempts, 2);
  assert.equal(controller.storageError, undefined);
  controller.dispose();
});

test('corrupt restore preserves live state and reports its failure', async () => {
  const controller = new Controller(new Config(Mode.Dark), {
    load: async () => '{}', save: async () => {}
  });
  await assert.rejects(controller.restore());
  assert.equal(controller.config.mode, Mode.Dark);
  assert.ok(controller.storageError instanceof Error);
  controller.dispose();
});

test('dispose invalidates restoration but allows already accepted writes to finish', async () => {
  const load = deferred();
  const write = deferred();
  let saves = 0;
  const controller = new Controller(new Config(), {
    load: () => load.promise,
    save: async () => { saves++; await write.promise; }
  });
  const restoring = controller.restore(); await turn();
  controller.setMode(Mode.Dark);
  controller.dispose();
  load.resolve(encode(new Config(Mode.Light)));
  write.resolve();
  assert.equal(await restoring, false);
  await controller.flush();
  assert.equal(saves, 1);
  assert.equal(controller.config.mode, Mode.Dark);
});

test('observer exceptions do not poison state updates or prevent other subscribers', () => {
  const controller = new Controller();
  let observed = 0;
  controller.subscribe(() => { throw new Error('observer'); });
  controller.subscribe(() => { observed++; });
  controller.setMode(Mode.Dark);
  assert.equal(observed, 1);
  assert.equal(controller.config.mode, Mode.Dark);
  controller.dispose();
});
