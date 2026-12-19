// =====================================================================
//  CẤU HÌNH — chỉ cần sửa file này.
//  Lấy 2 giá trị đầu tiên ở Supabase Dashboard → Project Settings → API
//  (hoặc nút "Connect" ở đầu trang dự án).
// =====================================================================
window.SCN_CONFIG = {
  // Project URL, dạng https://abcdxyz.supabase.co
  SUPABASE_URL: "https://yssbjsloahnqmmvlaplx.supabase.co/rest/v1/",

  // Khóa công khai: "anon public" hoặc "Publishable key" (sb_publishable_...).
  // Khóa này được phép để công khai trên web. TUYỆT ĐỐI KHÔNG dùng khóa
  // "service_role" hay "secret".
  SUPABASE_ANON_KEY: "sb_publishable_FlreCO4SBmZJ0DEVDUPyrg_Q93M9vsD",

  // Tên hiện trên màn hình đăng nhập.
  CLASS_NAME: "Sổ chủ nhiệm",

  // Cho phép học sinh đăng nhập bằng "tên đăng nhập" thay vì email.
  // Tên đăng nhập "an.nguyen" sẽ được lưu thành an.nguyen@<tên miền này>.
  // Không có email nào được gửi đi (vì đã tắt "Confirm email").
  // Nên dùng tên miền của trường (VD: "thptabc.edu.vn"). Để "" nếu muốn
  // học sinh bắt buộc dùng email thật.
  USERNAME_DOMAIN: "DIEN_TEN_MIEN_TRUONG.edu.vn"
};
