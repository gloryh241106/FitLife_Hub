import { test, expect } from '@playwright/test';

async function slideTo(page, selector, label) {
  await expect(page.locator(`${selector} .sliding-highlight`)).toHaveAttribute('data-ready', 'true');
  return page.locator(selector).evaluate(async (track, name) => {
    const highlight = track.querySelector('.sliding-highlight');
    const x = () => new DOMMatrixReadOnly(getComputedStyle(highlight).transform).m41;
    const before = x();
    track.querySelector(`button[aria-label="${name}"]`)?.click();
    if (name === 'Opt' || name === 'Base') [...track.querySelectorAll('button')].find(button => button.textContent.trim().startsWith(name)).click();
    await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
    const transition = highlight.getAnimations().find(animation => animation.transitionProperty === 'transform');
    if (!transition) return { before, animated: false };
    transition.pause();
    const duration = transition.effect.getTiming().duration;
    transition.currentTime = duration / 2;
    const middle = x();
    transition.finish();
    return { before, middle, after: x(), duration, animated: true };
  }, label);
}

test('theme and Base/Opt highlights slide through intermediate positions, including rapid changes', async ({ page }) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto('/#KB03');
  await expect(page.getByRole('heading', { name: 'Flash sale', exact: true })).toBeVisible();
  for (const [selector, label] of [['.theme-options', 'Xanh lục vườn ngọc'], ['.theme-options', 'Hồng ngân hà'], ['.mode-switch', 'Opt'], ['.mode-switch', 'Base']]) {
    const motion = await slideTo(page, selector, label);
    expect(motion.animated, `${selector}: ${label}`).toBe(true);
    expect(motion.duration).toBeGreaterThanOrEqual(300);
    expect(motion.middle).toBeGreaterThan(Math.min(motion.before, motion.after));
    expect(motion.middle).toBeLessThan(Math.max(motion.before, motion.after));
  }
  await page.locator('.theme-options').evaluate(track => {
    const buttons = track.querySelectorAll('button'); buttons[1].click(); buttons[2].click(); buttons[3].click();
  });
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'green');
  await expect.poll(async () => page.locator('.theme-options').evaluate(track => {
    const selected = track.querySelector('button[aria-pressed="true"]');
    const indicator = track.querySelector('.sliding-highlight').getBoundingClientRect();
    return Math.abs(selected.getBoundingClientRect().x - indicator.x);
  })).toBeLessThan(1);
  await expect(page.getByRole('button', { name: 'Chạy KB03 · Base' })).toBeVisible();
});

test('sidebar hover and pointer clicks near its lower edge never create a horizontal scrollbar', async ({ page }) => {
  for (const size of [{ width: 1440, height: 700 }, { width: 800, height: 700 }]) {
    await page.setViewportSize(size);
    await page.goto('/#KB03');
    await expect(page.getByRole('heading', { name: 'Flash sale', exact: true })).toBeVisible();
    await page.locator('a[href="#catalog"]').hover();
    const nav = page.locator('.sidebar-navigation');
    const baseline = await nav.evaluate(el => ({ width: el.clientWidth, height: el.clientHeight }));
    for (let i = 0; i < 5; i++) {
      const bounds = await nav.boundingBox();
      await page.mouse.click(bounds.x + bounds.width / 2, bounds.y + bounds.height - 2);
      const samples = await nav.evaluate(async el => {
        const frames = [];
        for (let frame = 0; frame < 12; frame++) {
          await new Promise(requestAnimationFrame);
          frames.push({ width: el.clientWidth, height: el.clientHeight, overflow: el.scrollWidth - el.clientWidth, left: el.scrollLeft });
        }
        return frames;
      });
      for (const frame of samples) {
        expect(frame.overflow).toBe(0);
        expect(frame.left).toBe(0);
        expect(frame.width).toBe(baseline.width);
        expect(frame.height).toBe(baseline.height);
      }
    }
    await nav.evaluate(el => { el.scrollTop = el.scrollHeight; });
    expect(await nav.evaluate(el => el.scrollTop)).toBeGreaterThan(0);
    await page.getByRole('link', { name: 'Sản phẩm & tồn kho' }).click();
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Mọi sản phẩm, một góc nhìn.');
  }
});

test('sliding highlights respect reduced motion and align after mobile resizing', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.goto('/#KB03');
  await page.getByRole('button', { name: 'Xanh lam mây trời' }).click();
  await page.getByRole('button', { name: /^Opt/ }).click();
  for (const width of [390, 320, 800, 1440]) {
    await page.setViewportSize({ width, height: 850 });
    for (const selector of ['.theme-options', '.mode-switch']) {
      await expect.poll(() => page.locator(selector).evaluate(track => {
        const selected = track.querySelector('button[aria-pressed="true"]').getBoundingClientRect();
        const indicator = track.querySelector('.sliding-highlight').getBoundingClientRect();
        return Math.abs(selected.x - indicator.x) + Math.abs(selected.width - indicator.width);
      })).toBeLessThan(2);
      const alignment = await page.locator(selector).evaluate(track => {
        const indicator = track.querySelector('.sliding-highlight');
        const selected = track.querySelector('button[aria-pressed="true"]').getBoundingClientRect();
        const box = indicator.getBoundingClientRect();
        return { delta: Math.abs(box.x - selected.x) + Math.abs(box.width - selected.width), duration: getComputedStyle(indicator).transitionDuration };
      });
      expect(alignment.duration).toBe('0s');
      expect(alignment.delta).toBeLessThan(2);
    }
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  }
});
