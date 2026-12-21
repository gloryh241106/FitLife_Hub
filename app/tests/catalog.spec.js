import { test, expect } from '@playwright/test';

test('branch and staff catalog: add, edit, search, delete', async ({ page }) => {
  page.on('dialog', dialog => dialog.accept());
  await page.setViewportSize({ width: 1440, height: 1000 });
  await page.goto('/#hr');
  await page.getByRole('button', { name: 'Nhân viên', exact: true }).click();
  await page.getByRole('button', { name: 'Thêm nhân viên' }).click();
  await page.getByLabel('Mã nhân viên').fill('NV999');
  await page.getByLabel('Họ tên').fill('Nhân viên thử');
  await page.getByLabel('Số điện thoại').fill('0201000999');
  await page.getByLabel('Lương cơ bản').fill('8000000');
  await page.getByRole('button', { name: 'Lưu' }).click();
  await expect(page.getByText('Đã thêm nhân viên NV999.')).toBeVisible();
  await page.getByRole('button', { name: 'Sửa NV999' }).click();
  await expect(page.getByLabel('Mã nhân viên')).toHaveCount(0);
  await page.getByLabel('Họ tên').fill('Nhân viên đã sửa');
  await page.getByRole('button', { name: 'Lưu' }).click();
  await page.getByRole('textbox', { name: 'Tìm mã hoặc tên' }).fill('NV999');
  await page.getByRole('button', { name: 'Tìm', exact: true }).click();
  await expect(page.getByRole('cell', { name: 'Nhân viên đã sửa' })).toBeVisible();
  await page.getByRole('button', { name: 'Xóa NV999' }).click();
  await expect(page.getByText('0 dòng · trang 1')).toBeVisible();
});

test('catalog form fits mobile viewport', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto('/#hr');
  await page.getByRole('button', { name: 'Thêm chi nhánh' }).click();
  await expect(page.getByLabel('Mã chi nhánh')).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)).toBe(true);
});

test('member screen (P4.04): add, edit, search, delete; loyalty columns are read-only', async ({ page }) => {
  page.on('dialog', dialog => dialog.accept());
  await page.setViewportSize({ width: 1440, height: 1000 });
  await page.goto('/#members');
  await expect(page.getByRole('heading', { name: 'Hội viên & Loyalty', level: 1 })).toBeVisible();
  await expect(page.getByRole('columnheader', { name: 'Hang', exact: true })).toBeVisible();
  await page.getByRole('button', { name: 'Thêm hội viên' }).click();
  await expect(page.getByLabel('Điểm')).toHaveCount(0);
  await page.getByLabel('Mã hội viên').fill('990001');
  await page.getByLabel('Họ tên').fill('Hội viên thử');
  await page.getByLabel('Ngày đăng ký').fill('2026-01-01');
  await page.getByLabel('Số điện thoại').fill('0900000001');
  await page.getByRole('button', { name: 'Lưu' }).click();
  await expect(page.getByText('Đã thêm hội viên 990001.')).toBeVisible();
  await page.getByRole('button', { name: 'Sửa 990001' }).click();
  await expect(page.getByLabel('Mã hội viên')).toHaveCount(0);
  await page.getByLabel('Họ tên').fill('Hội viên đã sửa');
  await page.getByRole('button', { name: 'Lưu' }).click();
  await page.getByRole('textbox', { name: 'Tìm mã hoặc tên' }).fill('990001');
  await page.getByRole('button', { name: 'Tìm', exact: true }).click();
  await expect(page.getByRole('cell', { name: 'Hội viên đã sửa' })).toBeVisible();
  await page.getByRole('button', { name: 'Xóa 990001' }).click();
  await expect(page.getByText('0 dòng · trang 1')).toBeVisible();
});

test('KB08 and KB10 run in Base and Opt with the same parameters', async ({ page }) => {
  await page.setViewportSize({ width: 1440, height: 1000 });
  for (const id of ['KB08', 'KB10']) {
    await page.goto(`/#${id}`);
    for (const mode of ['Base', 'Opt']) {
      await page.getByRole('button', { name: mode, exact: true }).click();
      await page.getByRole('button', { name: `Chạy ${id} · ${mode}` }).click();
      await expect(page.getByText(`dbo.usp_${id}_${mode}`, { exact: false }).first()).toBeAttached();
    }
  }
});
