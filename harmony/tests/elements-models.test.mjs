import assert from 'node:assert/strict';
import test from 'node:test';
import { SxxwElementOption, SxxwPresentationSession, SxxwPresentationKind, SxxwDismissReason,
  validateSxxwOptions, validateSxxwActions, SxxwElementAction, sxxwCanOpenMenu, SxxwButtonVariant } from './ElementModels.ts';

import { elementButtonBackground, elementButtonForeground } from './ElementStyle.ts';
import { SxxwAppearance, SxxwColorToken, SxxwComponentColorToken, SxxwTheme } from './ElementTheme.ts';

test('buttons use the shared theme roles for hover and press while inactive variants retain their resting colors', () => {
  for (const appearance of [SxxwAppearance.Light, SxxwAppearance.Dark]) {
    const theme = new SxxwTheme(undefined, appearance);
    const color = (token) => theme.color(token).toRGBA();
    const role = (token) => theme.componentColor(token).toRGBA();
    for (const [variant, resting, highlighted, foreground] of [
      [SxxwButtonVariant.Filled, color(SxxwColorToken.brandDefault), color(SxxwColorToken.brandDefaultDim), SxxwColorToken.contentInverse],
      [SxxwButtonVariant.Tonal, role(SxxwComponentColorToken.buttonTonalBackground), role(SxxwComponentColorToken.buttonTonalHover), SxxwColorToken.contentPrimary],
      [SxxwButtonVariant.Outlined, 'transparent', color(SxxwColorToken.overlayHover), SxxwColorToken.contentPrimary],
      [SxxwButtonVariant.Text, 'transparent', color(SxxwColorToken.overlayHover), SxxwColorToken.brandDefault],
    ]) {
      assert.equal(elementButtonBackground(theme, variant, false, false, false), resting);
      assert.equal(elementButtonBackground(theme, variant, false, false, true), highlighted);
      assert.equal(elementButtonForeground(theme, variant, false, false), color(foreground));
      assert.equal(elementButtonBackground(theme, variant, true, false, true),
        resting === 'transparent' ? 'transparent' : role(SxxwComponentColorToken.buttonDisabledBackground));
      assert.equal(elementButtonBackground(theme, variant, false, true, true),
        variant === SxxwButtonVariant.Filled ? role(SxxwComponentColorToken.buttonLoadingBackground) :
          resting === 'transparent' ? 'transparent' : role(SxxwComponentColorToken.buttonDisabledBackground));
    }
  }
});

test('options keep stable IDs and empty/all-disabled menus cannot open', () => {
  assert.equal(sxxwCanOpenMenu([]), false);
  assert.equal(sxxwCanOpenMenu([new SxxwElementOption('x', 'Disabled', true)]), false);
  assert.equal(sxxwCanOpenMenu([new SxxwElementOption('x', 'Ready')]), true);
  assert.throws(() => validateSxxwOptions([new SxxwElementOption('x', 'One'),new SxxwElementOption('x', 'Two')]), /Duplicate/);
  assert.throws(() => new SxxwElementOption('', 'One'));
});

test('selection returns the original item, not its index or label', async () => {
  const session = new SxxwPresentationSession();
  const item = new SxxwElementOption('stable-b', 'Same label');
  const result = session.open();
  assert.equal(session.select(new SxxwElementOption('disabled', 'No', true)), false);
  assert.equal(session.isPresented, true);
  assert.equal(session.select(item), true);
  const resolved = await result;
  assert.equal(resolved.kind, SxxwPresentationKind.Selected);
  assert.equal(resolved.option, item);
  assert.equal(resolved.option.id, 'stable-b');
});

test('confirm/cancel/close races resolve each presentation exactly once', async () => {
  const session = new SxxwPresentationSession();
  let count = 0;
  const first = session.open();
  assert.equal(session.open(), first);
  first.then(() => count++);
  assert.equal(session.action('confirm'), true);
  assert.equal(session.cancel(SxxwDismissReason.Backdrop), false);
  assert.equal((await first).actionId, 'confirm');
  await Promise.resolve();
  assert.equal(count, 1);
  const second = session.open();
  assert.notEqual(second, first);
  session.cancel(SxxwDismissReason.Unmounted);
  const cancelled = await second;
  assert.equal(cancelled.kind, SxxwPresentationKind.Cancelled);
  assert.equal(cancelled.reason, SxxwDismissReason.Unmounted);
  assert.equal(cancelled.option, undefined);
});

test('cancel during an open notification still returns this presentation promise', async () => {
  const session = new SxxwPresentationSession();
  session.subscribe(() => { session.cancel(SxxwDismissReason.Back); });
  const result = session.open();
  assert.ok(result instanceof Promise);
  assert.equal((await result).reason, SxxwDismissReason.Back);
  assert.equal(session.isPresented, false);
});

test('throwing observers cannot hide the promise, block others, or poison completion', async () => {
  const errors = [];
  const session = new SxxwPresentationSession(error => errors.push(error));
  let notified = 0;
  session.subscribe(() => { throw new Error('observer'); });
  const unsubscribe = session.subscribe(() => notified++);
  const result = session.open();
  assert.ok(result instanceof Promise);
  assert.equal(notified, 1);
  session.cancel(SxxwDismissReason.Programmatic);
  assert.equal((await result).kind, SxxwPresentationKind.Cancelled);
  assert.equal(notified, 2);
  assert.equal(errors.length, 2);
  unsubscribe();
  session.open();
  session.cancel();
  assert.equal(notified, 2);
});


test('action IDs are checked at runtime, including dynamically replaced collections', () => {
  validateSxxwActions([new SxxwElementAction('save', 'Save')]);
  assert.throws(() => validateSxxwActions([new SxxwElementAction('save', 'Save'), new SxxwElementAction('save', 'Again')]), /Duplicate action/);
});

test('a presenter locks one result and holds its promise through native exit', async () => {
  const session = new SxxwPresentationSession();
  const detach = session.attachPresenter();
  const result = session.open();
  const sequence = session.presentationSequence;
  let deliveries = 0;
  result.then(() => deliveries++);
  assert.equal(session.action('confirm'), true);
  assert.equal(session.isPresented, false);
  assert.equal(session.isClosing, true);
  assert.equal(session.cancel(SxxwDismissReason.Back), false);
  assert.equal(session.open(), result);
  await Promise.resolve();
  assert.equal(deliveries, 0);
  assert.equal(session.acknowledgeDismissal(sequence), true);
  assert.equal((await result).actionId, 'confirm');
  assert.equal(deliveries, 1);
  assert.equal(session.acknowledgeDismissal(sequence), false);
  detach();
});

test('presenter removal resolves open waiters and preserves a previously accepted result', async () => {
  const cancelled = new SxxwPresentationSession();
  const remove = cancelled.attachPresenter();
  const pending = cancelled.open();
  remove(); remove();
  assert.equal((await pending).reason, SxxwDismissReason.Unmounted);
  const confirmed = new SxxwPresentationSession();
  const removeConfirmed = confirmed.attachPresenter();
  const accepted = confirmed.open();
  confirmed.action('saved');
  removeConfirmed();
  assert.equal((await accepted).kind, SxxwPresentationKind.Action);
  assert.equal((await accepted).actionId, 'saved');
});

test('a late native dismissal cannot complete a later presentation', async () => {
  const session = new SxxwPresentationSession();
  const detach = session.attachPresenter();
  const first = session.open();
  const oldSequence = session.presentationSequence;
  session.cancel(SxxwDismissReason.Back);
  session.acknowledgeDismissal(oldSequence);
  await first;
  const second = session.open();
  const sequence = session.presentationSequence;
  session.action('new');
  assert.equal(session.acknowledgeDismissal(oldSequence), false);
  assert.equal(session.isClosing, true);
  session.acknowledgeDismissal(sequence);
  assert.equal((await second).actionId, 'new');
  detach();
});
