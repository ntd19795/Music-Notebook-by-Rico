# Music Notebook by Rico

1. Giải nén ZIP. Tạo repository GitHub mới (public nếu muốn dùng runner miễn phí không giới hạn phút tiêu chuẩn; private nếu muốn giữ mã riêng, kiểm tra hạn mức).
2. Trên Windows, mở PowerShell tại thư mục giải nén. Cài Git for Windows nếu chưa có. Chạy các lệnh dưới đây, thay URL bằng URL repository của bạn:

```
git init
git add .
git commit -m "Initial app"
git branch -M main
git remote add origin https://github.com/USERNAME/REPO.git
git push -u origin main
```

3. GitHub > Actions > Build iPad IPA > Run workflow. Nếu không thấy, kiểm tra file .github/workflows/build.yml đã được tải lên.
4. Khi build thành công, mở lượt chạy và tải artifact MusicNotebook-IPA. Giải nén artifact để lấy MusicNotebook.ipa.
5. Mở Sideloadly, kết nối iPad, chọn IPA, ký bằng Apple ID. Bật Developer Mode nếu được yêu cầu. Gia hạn mỗi 7 ngày với tài khoản miễn phí.

Mã nguồn bản thử nghiệm, chưa được biên dịch trên macOS hay kiểm thử trên iPad. Nốt nhạc là ký hiệu đặt tự do, không phải trình soạn nhạc tự động. PDF xuất từng trang. Dữ liệu lưu cục bộ; không xóa app nếu chưa sao lưu. Không có dịch vụ mạng trong app.
