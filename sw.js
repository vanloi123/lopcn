// Sổ chủ nhiệm — cho phép mở trang khi không có mạng.
// Khi cập nhật trang, tăng số phiên bản dưới đây (v1 → v2…) để máy học sinh tải bản mới.
const VERSION = 'scn-v17';
const SHELL = ['./', 'index.html', 'config.js', 'manifest.webmanifest', 'icon.svg', 'icon-192.png', 'icon-512.png', 'vendor/supabase.js'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(VERSION).then(c => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', e => {
  e.waitUntil(caches.keys()
    .then(keys => Promise.all(keys.filter(k => k !== VERSION).map(k => caches.delete(k))))
    .then(() => self.clients.claim()));
});

const put = (req, res) => { if (res && (res.ok || res.type === 'opaque')) { const copy = res.clone(); caches.open(VERSION).then(c => c.put(req, copy)); } return res; };

self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);

  // Trang và cấu hình: lấy bản mới nhất khi có mạng, dùng bản đã lưu khi mất mạng.
  if (url.origin === location.origin && (req.mode === 'navigate' || url.pathname.endsWith('.html') || url.pathname.endsWith('config.js'))) {
    e.respondWith(fetch(req).then(r => put(req, r)).catch(() => caches.match(req).then(r => r || caches.match('index.html'))));
    return;
  }
  // Tệp của trang, phông chữ, ảnh minh chứng: dùng bản đã lưu, không có thì tải và lưu.
  const cacheable = url.origin === location.origin
    || url.hostname === 'fonts.googleapis.com' || url.hostname === 'fonts.gstatic.com'
    || url.pathname.includes('/storage/v1/object/public/');
  if (cacheable) {
    e.respondWith(caches.match(req).then(r => r || fetch(req).then(res => put(req, res))));
  }
  // Các yêu cầu dữ liệu tới Supabase luôn đi thẳng lên mạng.
});
