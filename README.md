# Lịch nghỉ phép của team

Web app một trang (`index.html`) chạy trên GitHub Pages, lưu dữ liệu ở Supabase (Diamond Project, các bảng `leave_*`).

## 1. Tạo tài khoản admin (làm 1 lần)

1. Vào Supabase, project **Diamond Project**, mục **Authentication > Users > Add user > Create new user**. Nhập email và mật khẩu, tích "Auto Confirm User".
2. Vào **SQL Editor**, chạy (thay email cho đúng):

   ```sql
   insert into public.leave_admins (email) values ('email-admin@congty.com');
   ```

   Muốn thêm admin thứ hai thì lặp lại hai bước trên.

## 2. Đăng lên GitHub Pages

1. Tạo repo mới trên GitHub (ví dụ `leave-calendar`), tải lên 3 file: `index.html`, `config.js` và `mau-nghi-phep.xlsx` (file mẫu Excel để nhân sự tải về).
2. Vào **Settings > Pages**, ở mục Source chọn **Deploy from a branch**, nhánh `main`, thư mục `/ (root)`, bấm Save.
3. Sau 1-2 phút, link app có dạng `https://<tên-github>.github.io/leave-calendar/`. Gửi link này cho cả team.

## 3. Dùng app

- **Nhân sự:** mở link, bấm "Đăng ký nghỉ", chọn tên rồi bấm vào từng ngày muốn nghỉ trên lịch (có thể sang tháng khác, giữ Shift để chọn cả khoảng). Thứ bảy, chủ nhật không tính và không chọn được. Đơn ở trạng thái chờ duyệt, chưa hiện trên lịch.
- **Đăng ký bằng Excel:** bấm "Excel", tải file mẫu, điền mỗi dòng một đợt nghỉ (Họ và tên, Từ ngày, Đến ngày, Ghi chú), chọn file để xem trước rồi gửi. Dòng lỗi được báo rõ và bị bỏ qua.
- **Admin:** bấm "Admin" để đăng nhập. Sau đó có 3 việc:
  - "Chờ duyệt": duyệt hoặc từ chối đơn. Chỉ đơn được duyệt mới hiện trên lịch.
  - "Thêm ngày nghỉ": điền tay, tự động được duyệt.
  - "Nhân sự": dán danh sách tên (mỗi dòng một người), ẩn hoặc xóa người.
- Giao diện sáng/tối đổi bằng nút mặt trời/mặt trăng ở góc trên.

## Ghi chú bảo mật

- Khóa trong `config.js` là khóa công khai, được phép nằm trong trang web. Quyền duyệt, sửa, xóa được chặn ở phía Supabase (Row Level Security), chỉ email có trong bảng `leave_admins` mới làm được.
- Người ngoài không đăng nhập chỉ xem được ngày nghỉ đã duyệt và gửi được đơn mới ở trạng thái chờ duyệt. Ai có link đều gửi được đơn, nên đơn lạ cứ bấm Từ chối.
