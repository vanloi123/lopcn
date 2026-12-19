# Sổ chủ nhiệm — hướng dẫn triển khai

Ứng dụng web quản lý lớp chủ nhiệm: sĩ số, trực nhật (theo tổ hoặc theo bàn), nhiệm vụ kèm ảnh minh chứng, quỹ lớp, thi đua, ký túc xá, trao đổi. Dữ liệu lưu trên **Supabase**, trang chạy trên **GitHub Pages**. Học sinh đăng nhập bằng tài khoản riêng của trang. Trang vẫn mở được và ghi tạm khi mất mạng, rồi tự gửi lên khi có mạng lại.

Tổng thời gian cài đặt: khoảng 20 phút.

---

## Các tệp trong thư mục

| Tệp | Dùng để |
|---|---|
| `index.html` | Toàn bộ ứng dụng |
| `config.js` | **Tệp duy nhất bạn cần sửa** — địa chỉ và khóa Supabase |
| `supabase/schema.sql` | Tạo cơ sở dữ liệu, phân quyền, kho ảnh |
| `sw.js`, `manifest.webmanifest`, `icon-*.png`, `icon.svg` | Chạy khi mất mạng, cài lên màn hình điện thoại |
| `vendor/` | Thư viện Supabase và bộ đọc Excel (đi kèm để chạy khi mất mạng) |
| `.nojekyll` | Để GitHub Pages phục vụ đúng các tệp |

---

## Bước 1 — Tạo dự án Supabase

1. Vào <https://supabase.com>, đăng nhập (có thể dùng tài khoản GitHub), bấm **New project**.
2. Đặt tên (VD: `so-chu-nhiem-10a3`), đặt mật khẩu cơ sở dữ liệu (cất giữ cẩn thận), chọn vùng **Southeast Asia (Singapore)** cho nhanh nhất ở Việt Nam. Bấm **Create**.
3. Chờ 1–2 phút cho dự án khởi tạo xong.

## Bước 2 — Tạo cơ sở dữ liệu

1. Ở menu trái, mở **SQL Editor** → **New query**.
2. Mở tệp `supabase/schema.sql`, sao chép **toàn bộ**, dán vào ô soạn thảo, bấm **Run**.
3. Thấy dòng “Success” là xong. (Chạy lại lần nữa cũng không sao.)

Lệnh này tạo:
- Bảng dữ liệu lớp và bảng giáo viên.
- Quy tắc phân quyền ngay trên máy chủ (xem mục “Phân quyền” bên dưới).
- Kho ảnh minh chứng `minhchung`.
- Cập nhật trực tiếp giữa các máy (realtime).

## Bước 3 — Cài đặt đăng nhập

1. Mở **Authentication** → **Sign In / Providers** (hoặc **Providers**) → **Email**.
2. Đảm bảo **Enable Email provider** đang bật và **Allow new users to sign up** đang bật.
3. **Tắt “Confirm email”** rồi bấm **Save**. Bước này cho phép học sinh đăng ký bằng *tên đăng nhập* mà không cần hộp thư.

## Bước 4 — Điền cấu hình

1. Ở Supabase, bấm nút **Connect** ở đầu trang dự án (hoặc **Project Settings → API**).
2. Sao chép **Project URL** và khóa công khai (**anon public**, hoặc **Publishable key** dạng `sb_publishable_…`).
   > ⚠️ Không bao giờ dùng khóa **service_role** hay **secret** trong trang web.
3. Mở `config.js` và điền:
   ```js
   SUPABASE_URL: "https://xxxxxxxx.supabase.co",
   SUPABASE_ANON_KEY: "sb_publishable_xxxxxxxx",
   CLASS_NAME: "Lớp 10A3",
   USERNAME_DOMAIN: "thptabc.edu.vn"
   ```
   `USERNAME_DOMAIN` cho phép học sinh đăng nhập bằng tên đăng nhập (VD `an.nguyen`). Ở máy chủ, tài khoản được lưu thành `an.nguyen@thptabc.edu.vn`, nhưng không có email nào được gửi đi. Nên dùng tên miền thật của trường. Để `""` nếu muốn mọi người phải dùng email thật.

## Bước 5 — Đưa lên GitHub Pages

1. Đăng nhập <https://github.com>, bấm **New repository**. Đặt tên (VD: `so-chu-nhiem`), chọn **Public**, bấm **Create repository**.
2. Bấm **uploading an existing file**. Kéo thả **toàn bộ nội dung** thư mục này vào (giữ nguyên thư mục `vendor/` và `supabase/`). Bấm **Commit changes**.
   - Tệp `.nojekyll` có thể bị ẩn trên máy tính. Nếu không tải lên được thì bỏ qua, trang vẫn chạy.
3. Vào **Settings** → **Pages**. Ở **Source** chọn **Deploy from a branch**, branch **main**, thư mục **/ (root)**, rồi bấm **Save**.
4. Chờ 1–2 phút. GitHub hiện địa chỉ dạng `https://ten-cua-ban.github.io/so-chu-nhiem/`.
5. Quay lại Supabase → **Authentication** → **URL Configuration**. Điền địa chỉ trên vào **Site URL**, rồi **Save**.

## Bước 6 — Giáo viên vào trước

1. Mở địa chỉ trang, bấm **Tạo tài khoản**. Nên dùng email thật của bạn để đăng ký.
2. Sau khi vào, trên cùng có dải vàng **“Nhận quyền giáo viên”**. Bấm vào đó. Chỉ người **đầu tiên** bấm mới nhận được quyền, nên hãy làm bước này **trước khi** gửi link cho học sinh.
3. Vào **Cài đặt** để điền tên lớp, năm học và số tổ.
4. Vào **Học sinh** → **Tải file danh sách** để nhập file Excel/CSV từ phần mềm của trường. Bấm **File mẫu** nếu cần file đúng định dạng.

## Bước 7 — Cấp tài khoản cho học sinh

1. Gửi đường link trang cho học sinh (qua Zalo…).
2. Mỗi em bấm **Tạo tài khoản**, đặt tên đăng nhập và mật khẩu (ít nhất 6 ký tự), rồi **chọn đúng tên mình**.
3. Giáo viên vào **Học sinh**, lọc **Chờ xác nhận**, bấm **Xác nhận** từng em. Trước khi được xác nhận, học sinh chỉ thấy danh sách tên và chưa xem hay ghi được dữ liệu lớp.
4. Quyền cán sự tự có theo **chức vụ** trong danh sách: lớp trưởng, lớp phó, bí thư, thủ quỹ, và trưởng phòng KTX (chọn trong mục Ký túc xá → Phòng ở).

**Học sinh quên mật khẩu:** giáo viên mở tên em đó trong mục Học sinh → **Đặt lại mật khẩu**, rồi báo mật khẩu mới cho em.

**Cài lên điện thoại như ứng dụng:**
- Chrome trên Android: menu ⋮ → **Thêm vào màn hình chính**.
- Safari trên iPhone: nút Chia sẻ → **Thêm vào MH chính**.

---

## Phân quyền (được máy chủ kiểm soát)

| Việc | Giáo viên | Lớp trưởng, lớp phó, bí thư | Thủ quỹ | Trưởng phòng KTX | Học sinh đã xác nhận |
|---|:-:|:-:|:-:|:-:|:-:|
| Sửa danh sách lớp, phòng KTX, cài đặt | ✓ | | | | |
| Xem thông tin riêng (ngày sinh, SĐT phụ huynh, địa chỉ) | ✓ | | | | |
| Duyệt minh chứng, ghim thông báo, xóa tin nhắn | ✓ | | | | |
| Báo sĩ số, chấm thi đua | ✓ | ✓ | | | |
| Ghi thu chi quỹ lớp | ✓ | | ✓ | | |
| Điểm danh tối phòng mình | ✓ | | | ✓ | |
| Kiểm tra vệ sinh phòng | ✓ | ✓ | | ✓ | |
| Nộp ảnh minh chứng, nhắn tin | ✓ | ✓ | ✓ | ✓ | ✓ |

Thêm giáo viên thứ hai (VD: phó chủ nhiệm):
1. Người đó tự tạo tài khoản trên trang trước.
2. Chạy lệnh sau trong SQL Editor, thay bằng email của người đó:
   ```sql
   insert into public.teachers (user_id) select id from auth.users where email = 'email@truong.edu.vn' on conflict do nothing;
   ```
   Nếu người đó đăng ký bằng tên đăng nhập, email sẽ là `tendangnhap@<USERNAME_DOMAIN>`.

---

## Khi không có mạng

- Đã mở trang ít nhất một lần khi có mạng, sau đó vẫn mở được dù mất mạng. Dữ liệu hiện ra là bản lưu lần gần nhất.
- Mọi thay đổi (sĩ số, điểm danh tối, tin nhắn, ảnh minh chứng…) được lưu trên máy và tự gửi khi có mạng. Góc trên màn hình hiện số thay đổi đang chờ gửi.
- Muốn chuyển dữ liệu cho máy khác mà không cần mạng: vào **Cài đặt → Chuyển dữ liệu không cần mạng**. Ảnh không đi kèm cách này.

## Cập nhật phiên bản mới

1. Tải các tệp mới lên GitHub, ghi đè tệp cũ. **Không ghi đè `config.js`** của bạn.
2. Mở `sw.js` và tăng `VERSION` (VD `scn-v1` → `scn-v2`) để máy học sinh nhận bản mới.

## Lưu ý

- **Dữ liệu cá nhân học sinh:** trang lưu họ tên, và có thể lưu ngày sinh, SĐT phụ huynh, địa chỉ. Hãy làm theo quy định của nhà trường về bảo vệ dữ liệu cá nhân, xin đồng ý của phụ huynh khi cần, và chỉ nhập những thông tin thật sự cần dùng.
- **Ảnh minh chứng** nằm trong kho công khai với đường dẫn ngẫu nhiên khó đoán. Người không có đường dẫn sẽ không xem được, nhưng ai có đường dẫn thì mở được. Đừng chụp những ảnh nhạy cảm.
- **Gói miễn phí của Supabase** có giới hạn dung lượng, và dự án có thể bị tạm dừng nếu lâu không có ai dùng. Xem chi tiết ở trang giá của Supabase. Ảnh được thu nhỏ trước khi tải lên để tiết kiệm dung lượng.
- **Sao lưu:** thỉnh thoảng vào **Học sinh → Xuất Excel**. Supabase cũng có mục sao lưu trong phần Database.

## Gặp lỗi?

| Hiện tượng | Cách xử lý |
|---|---|
| Trang báo “chưa được kết nối với cơ sở dữ liệu” | Kiểm tra lại `config.js` (Bước 4) |
| Tạo tài khoản báo “Máy chủ đang bật Confirm email” | Làm lại Bước 3 |
| Tạo tài khoản bằng tên đăng nhập báo “không chấp nhận địa chỉ” | Đổi `USERNAME_DOMAIN` sang tên miền thật của trường, hoặc để học sinh dùng email thật |
| Học sinh báo “chưa ghi được dữ liệu” | Giáo viên chưa bấm Xác nhận cho em đó |
| Không thấy nút “Nhận quyền giáo viên” | Lớp đã có giáo viên. Thêm giáo viên bằng lệnh SQL ở mục Phân quyền |
| Thay đổi không đồng bộ giữa các máy | Kiểm tra đã chạy đủ `schema.sql` (phần realtime); thử tải lại trang |
