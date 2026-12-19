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
