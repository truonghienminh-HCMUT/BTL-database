const { createHash, randomUUID } = require('node:crypto');
const { link, mkdir, stat, unlink, writeFile } = require('node:fs/promises');
const path = require('node:path');
const express = require('express');
const { fail, str } = require('./common');

const imageUrlPrefix = '/api/ban-hang/anh-san-pham/';
const imageName = /^[a-f0-9]{64}\.(jpg|png|webp)$/;
const mimeTypes = { jpg: 'image/jpeg', png: 'image/png', webp: 'image/webp' };
const imageDirectory = process.env.PRODUCT_IMAGE_DIR
    ? path.resolve(process.env.PRODUCT_IMAGE_DIR)
    : path.resolve(__dirname, '../../uploads/products');
const megabyte = 1024 * 1024;
const maxImages = 30;
const imageBody = express.raw({ type: 'multipart/form-data', limit: 16 * megabyte, inflate: false });

function detectFormat(bytes) {
    if (bytes.length >= 24 && bytes.subarray(0, 8).toString('hex') === '89504e470d0a1a0a' &&
        bytes.toString('ascii', 12, 16) === 'IHDR') return 'png';
    if (bytes.length >= 12 && bytes.subarray(0, 3).toString('hex') === 'ffd8ff') return 'jpg';
    if (bytes.length >= 20 && bytes.toString('ascii', 0, 4) === 'RIFF' &&
        bytes.toString('ascii', 8, 12) === 'WEBP' &&
        ['VP8 ', 'VP8L', 'VP8X'].includes(bytes.toString('ascii', 12, 16))) return 'webp';
}

async function parseProductInput(req) {
    if (!req.is('multipart/form-data')) return { product: req.body ?? {}, uploads: [] };

    let form, product;
    try {
        form = await new Request('http://localhost', {
            method: 'POST',
            headers: { 'content-type': req.get('content-type') },
            body: req.body
        }).formData();
        product = JSON.parse(form.get('sanPham'));
    } catch {
        fail(57000, 'Không đọc được dữ liệu sản phẩm hoặc tệp ảnh đã chọn.');
    }
    if (!product || typeof product !== 'object' || Array.isArray(product))
        fail(57000, 'Thông tin sản phẩm không hợp lệ.');

    const files = form.getAll('anh');
    if (files.length > maxImages) fail(57000, 'Mỗi sản phẩm có tối đa 30 ảnh.');
    let total = 0;
    const uploads = new Map();
    for (const file of files) {
        if (typeof file === 'string' || !file.size) fail(57000, 'Tệp ảnh rỗng hoặc không hợp lệ.');
        if (file.size > 5 * megabyte) fail(57000, 'Mỗi tệp ảnh phải có dung lượng tối đa 5 MB.');
        total += file.size;
        if (total > 15 * megabyte) fail(57000, 'Tổng dung lượng ảnh tải lên phải từ 15 MB trở xuống.');
        const bytes = Buffer.from(await file.arrayBuffer());
        const format = detectFormat(bytes);
        if (!format) fail(57000, 'Chỉ hỗ trợ tệp ảnh JPG, PNG hoặc WebP.');
        const name = `${createHash('sha256').update(bytes).digest('hex')}.${format}`;
        uploads.set(name, { name, url: imageUrlPrefix + name, bytes });
    }
    return { product, uploads: [...uploads.values()] };
}

async function productPhotoUrls(value, uploads) {
    if (!Array.isArray(value) || value.length > maxImages) fail(57000, 'Mỗi sản phẩm có tối đa 30 ảnh.');
    const uploadedUrls = new Set(uploads.map(item => item.url));
    const photos = value.map(item => str(item, 400));
    if (new Set(photos.map(photo => photo.toLowerCase())).size !== photos.length)
        fail(57000, 'Danh sách ảnh có URL bị trùng.');

    const merged = new Set([...photos, ...uploadedUrls]);
    if (merged.size > maxImages) fail(57000, 'Mỗi sản phẩm có tối đa 30 ảnh.');
    for (const photo of photos) {
        if (uploadedUrls.has(photo)) continue;
        if (photo.startsWith(imageUrlPrefix)) {
            const name = photo.slice(imageUrlPrefix.length);
            if (!imageName.test(name)) fail(57000, 'Đường dẫn ảnh đã tải lên không hợp lệ.');
            const file = await stat(path.join(imageDirectory, name)).catch(error => {
                if (error.code !== 'ENOENT') throw error;
            });
            if (!file?.isFile()) fail(57000, 'Không tìm thấy tệp ảnh đã tải lên. Vui lòng chọn lại ảnh.');
            continue;
        }
        if (!URL.canParse(photo) || !['http:', 'https:'].includes(new URL(photo).protocol))
            fail(57000, 'URL ảnh phải bắt đầu bằng http:// hoặc https://.');
    }
    return [...merged];
}

async function storeProductImages(uploads) {
    if (!uploads.length) return;
    await mkdir(imageDirectory, { recursive: true });
    for (const { name, bytes } of uploads) {
        const file = path.join(imageDirectory, name);
        const staged = path.join(imageDirectory, `.${randomUUID()}.part`);
        try {
            await writeFile(staged, bytes, { flag: 'wx' });
            await link(staged, file);
        } catch (error) {
            if (error.code !== 'EEXIST') throw error;
        } finally {
            await unlink(staged).catch(error => {
                if (error.code !== 'ENOENT') throw error;
            });
        }
    }
}

function sendProductImage(req, res, next) {
    const name = req.params.name;
    const match = imageName.exec(name);
    if (!match) return next();
    res.set('X-Content-Type-Options', 'nosniff').type(mimeTypes[match[1]]);
    res.sendFile(name, { root: imageDirectory, immutable: true, maxAge: '1y' }, error => {
        if (!error) return;
        if (!res.headersSent) res.removeHeader('Content-Type');
        if (error.status === 404) return next();
        next(error);
    });
}

module.exports = { imageBody, parseProductInput, productPhotoUrls, storeProductImages, sendProductImage };
