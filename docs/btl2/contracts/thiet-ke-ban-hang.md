# Thiết kế website bán cà phê CO2013


**Đặc tả đề xuất cho 3A và 3B.** Website cho khách chọn phiên bản và topping, đặt hàng, thanh toán, theo dõi đơn và đánh giá sau mua. Quản trị viên quản lý thực đơn, xử lý đơn, giao hàng và xem báo cáo. Thiết kế dùng lược đồ SQL Server 22 bảng hiện tại, với các quy tắc SC01–SC21 được ghi trong báo cáo 1A. Các API bán hàng dưới đây thuộc phần mở rộng của ứng dụng. Các màn hình 3.1–3.3 tiếp tục dùng hợp đồng API v1. [Hợp đồng API v1](api-contract.md) · [Lược đồ](schema-contract.md) · [SC01–SC21](../report-final/phan-1a.md#đối-chiếu-sc01sc21)

## 1. Màn hình và quyền truy cập

| Người dùng | Màn hình | Thao tác |
|---|---|---|
| Khách chưa đăng nhập | Thực đơn, chi tiết món, đăng ký, đăng nhập | Tìm món theo tên hoặc danh mục, xem ảnh, biến thể, giá và trạng thái. Yêu cầu đăng nhập khi khách thao tác với giỏ. |
| Khách đã đăng nhập | Giỏ hàng, địa chỉ, xác nhận đơn | Chọn phiên bản, số lượng, topping và ghi chú. Sửa hoặc bỏ dòng giỏ, chọn địa chỉ, xem phí giao và giảm giá, xác nhận COD hoặc trực tuyến. |
| Khách đã đăng nhập | Đơn của tôi, chi tiết đơn, đánh giá | Xem tiến độ, phương thức và kết quả thanh toán. Hủy khi đủ điều kiện. Chấm 1–5 sao cho dòng mua sau khi đơn hoàn tất. |
| Quản trị viên | Danh mục, sản phẩm, phiên bản, mã giảm giá, đơn vị giao hàng | Quản lý danh mục cha–con, ảnh, sản phẩm và phân loại. Dùng màn hình CRUD phiên bản đã có. Quản lý mã, phạm vi áp dụng và đơn vị giao hàng. |
| Quản trị viên | Danh sách và chi tiết đơn, đánh giá, báo cáo | Xác nhận, chuẩn bị, bàn giao, ghi nhận kết quả giao hoặc hủy đơn. Tra và yêu cầu hoàn tiền, ẩn đánh giá. Dùng ba báo cáo BTL2 đã có. |

BE lấy `MaNguoiDung` từ phiên đăng nhập và kiểm tra quyền trên từng yêu cầu. Khách xem hoặc thay đổi địa chỉ, giỏ, đơn và đánh giá của chính mình. Quyền quản trị cần `TAI_KHOAN.TrangThai = Hoạt động` và `QUAN_TRI_VIEN.TrangThaiQuyen = Còn hiệu lực`. Đăng ký công khai chỉ tạo quyền khách. Dùng mật khẩu băm và phiên qua cookie `HttpOnly`, `Secure` khi triển khai HTTPS, kèm kiểm tra CSRF cho yêu cầu ghi. Dữ liệu seed hiện lưu giá trị đánh dấu trong `MatKhauHash`, nên demo đăng nhập cần tài khoản thử được tạo qua luồng xác thực. [SC01 và dữ liệu mẫu](../report-final/phan-1a.md) · [Seed](../../../database/seed/seed_data.sql)

## 2. Giỏ hàng và tạo đơn

1. **Chọn món.** Thực đơn công khai dùng tên, ảnh, danh mục, giá, quy cách và trạng thái từ DB. FE chỉ mở thao tác mua cho phiên bản `Đang bán` của sản phẩm `Đang kinh doanh`. BE kiểm tra lại cả lúc sửa giỏ và lúc đặt hàng.
2. **Ghi giỏ.** Mỗi khách tối đa một giỏ `Đang hoạt động`. Thêm đồ uống và các topping kèm thành các dòng riêng trong một giao dịch, dùng `STTDongMuaKem` trỏ về dòng đồ uống trong cùng giỏ. Topping mua riêng có trường này bằng `NULL`. Số phần topping kèm phải chia hết cho số ly. Khi đổi số ly, cập nhật số phần theo tỷ lệ trong cùng câu lệnh theo tập. Khi xóa dòng đồ uống, xử lý các dòng topping kèm trước. [SC02 và SC21](../report-final/phan-1a.md#đối-chiếu-sc01sc21)
3. **Tính trước khi đặt.** BE đọc lại các dòng giỏ và giá hiện hành, xác minh địa chỉ thuộc khách, tính phí giao từ cấu hình cửa hàng và kiểm tra mã giảm giá. Mã phải hoạt động, còn hạn, đạt ngưỡng tiền hàng, áp dụng cho mọi sản phẩm trong đơn và còn lượt. Tính số tiền hoặc phần trăm theo công thức SQL, sau đó trả tiền hàng, phí giao, giảm giá và tổng phải trả. Dùng mã xác nhận giá có thời hạn do BE tạo để phát hiện giỏ, giá, địa chỉ, phí hoặc giảm giá đã thay đổi trước khi khách gửi đơn. [SC03, SC07–SC10](../report-final/phan-1a.md#đối-chiếu-sc01sc21)
4. **Tạo đơn.** Trong một giao dịch SQL, khóa giỏ theo chủ sở hữu, khóa và kiểm tra lại giá, địa chỉ và lượt dùng mã. Tạo đầu đơn ở `Chờ xác nhận`, chụp địa chỉ và giá từng dòng vào đơn, sao chép quan hệ topping và ghi chú. Để trigger tính tiền hàng khi ghi chi tiết, rồi ghi khoản giảm và kiểm tra tổng cuối. Ghi lịch sử bước 1, chuyển giỏ thành `Đã chuyển thành đơn` và commit. Lỗi ở bất kỳ bước nào phải rollback toàn bộ. [SC02–SC14 và SC21](../report-final/phan-1a.md#đối-chiếu-sc01sc21)
5. **Gửi lại yêu cầu.** Mỗi `MaGioHang` chỉ sinh một đơn nhờ khóa duy nhất đã có. Khi cùng chủ giỏ gửi lại sau khi lần trước đã commit, trả đúng đơn đã tạo, kể cả khi mã xác nhận giá đã hết hạn. Khi giỏ còn hoạt động mà giá hoặc nội dung đã thay đổi, trả `409` để FE tải lại phần xác nhận. Sau khi đặt, thay đổi giá món hoặc địa chỉ trong sổ địa chỉ vẫn giữ giá và địa chỉ đã chụp trên đơn. [Khóa và cột của đơn](schema-contract.md#18-don_hang)

## 3. Xử lý đơn và thanh toán

### Quyết định FE–BE về tiền và giao hàng (08/12/2026)

- Demo nhận địa chỉ có `TinhThanhPho = TP. Hồ Chí Minh`, phí giao cố định **15.000đ/đơn**. Vì địa chỉ không có quận/huyện, phạm vi demo coi mọi địa chỉ TP.HCM là hợp lệ. BE chuẩn hóa cách viết tên thành phố khi kiểm tra. Báo giá có hiệu lực **10 phút** kể từ lúc BE tạo.
- `TienMonSauGiam = TongTienHang - SoTienGiamGia`; `TongTienPhaiTra = TienMonSauGiam + PhiGiaoHang`. `TongTienPhaiTra` là **số khách nhìn thấy và phải trả**, gồm phí giao ở cả hai phương thức. FE hiển thị tiền hàng, giảm giá, phí giao và tổng, không tự tính số tiền ghi giao dịch.
- **COD:** Sau khi khách đặt đơn, QTV tự chọn một `DON_VI_GIAO_HANG` đang `Hoạt động`. BE trả `TienUngCOD = TienMonSauGiam` cho màn hình QTV; QTV xác nhận đã nhận tiền ứng thực tế rồi BE mới ghi giao dịch thu COD `Thành công` với `SoTien = TienUngCOD`. Khách trả `TongTienPhaiTra` cho tài xế khi nhận. Ví dụ tiền hàng 80.000đ, giảm 8.000đ, ship 15.000đ: khách trả **87.000đ**, tài xế ứng quán **72.000đ**. Hiển thị số tiền không đồng nghĩa đã nhận tiền.
- **Trực tuyến:** Khách thanh toán **mô phỏng** toàn bộ `TongTienPhaiTra` trước khi giao; không chọn ngân hàng, không tạo QR chuyển khoản thật, không tuyên bố đã nhận tiền thật. Kết quả thành công/thất bại do endpoint demo có quyền QTV xác nhận, FE khách đọc trạng thái từ BE. Hoàn tiền trực tuyến cũng là giao dịch mô phỏng gắn với giao dịch gốc và bằng số tiền đã thu.
- Phí giao và việc thanh toán cho đơn vị vận chuyển được đối soát **ngoài hệ thống**. Khi COD giao thất bại sau lúc đã ứng, ứng dụng giữ bản ghi giao dịch đã nhận và ghi lý do hủy; tài xế và đơn vị vận chuyển tự xử lý khoản ứng ngoài phạm vi BTL. Không tính đơn hủy vào doanh thu đơn hoàn tất.
- Giữ **13 tài khoản** mẫu: 9 khách, 5 QTV, `ND009` kiêm hai vai trò, `ND013` bị khóa và hết quyền QTV. Giá trị `DEMO-ONLY-*` trong seed không phải hash đăng nhập; quy trình seed dev phải thay bằng hash mật khẩu thử cho đủ các tài khoản, không lưu mật khẩu thô trong repo.

**Điều kiện triển khai DB.** Bản dựng SQL mới dùng `DON_HANG.SoTienGiaoDichKyVong` để khóa ngoại kiểm tra thu COD bằng tiền món sau giảm và thu/hoàn trực tuyến bằng tổng khách trả. BE bật thao tác ghi ứng COD sau khi kết nối bản dựng này. Với COD có `TienMonSauGiam = 0`, từ chối báo giá và đặt COD vì lược đồ yêu cầu `SoTien > 0`. [Schema và kết quả kiểm thử](../../../database/changelog.txt)

**Báo cáo QTV.** Trả riêng `DoanhThuTienMon = SUM(TongTienHang - SoTienGiamGia)` trên đơn `Hoàn tất`, `PhiGiaoKhachTra = SUM(PhiGiaoHang)` trên cùng tập đơn, và `TongKhachTra = SUM(TongTienPhaiTra)`. Có bộ lọc theo mốc hoàn tất trong lịch sử trạng thái, không lấy ngày đặt làm ngày ghi nhận doanh thu. Trình bày riêng số tiền đã ghi nhận thu theo giao dịch, đơn đang xử lý, đơn hủy và hoàn tiền; khoản ứng COD ở đơn chưa hoàn tất hoặc đã hủy không phải doanh thu đơn hoàn tất. Báo cáo `sp_ThongKeBanChay` hiện cộng thành tiền dòng trước giảm, không dùng làm tổng doanh thu thực nhận của quán. Với thanh toán trực tuyến demo, chỉ ghi **số liệu mô phỏng**.


| Trạng thái hiện tại | Thao tác và trạng thái tiếp theo | Điều kiện chính |
|---|---|---|
| `Chờ xác nhận` | QTV xác nhận → `Đã xác nhận`. Khách hoặc QTV hủy → `Đã hủy`. | Khách chỉ hủy đơn của mình khi chưa thu thành công và không có lần thu chờ. QTV hủy khi không có lần thu chờ. Bắt buộc lý do hủy. |
| `Đã xác nhận` | QTV bắt đầu chuẩn bị → `Đang chuẩn bị`, hoặc hủy → `Đã hủy`. | Hủy cần lý do và không còn lần thu chờ. Đơn trực tuyến đã thu thành công được đưa vào luồng hoàn. |
| `Đang chuẩn bị` | QTV phân công giao và bàn giao → `Đang giao`. | Đơn vị giao phải hoạt động. Trước khi bàn giao phải thu trực tuyến thành công hoặc đã nhận đủ tiền ứng COD từ tài xế. Chỉ bàn giao một lần. |
| `Đang giao` | Ghi nhận giao thành công → `Hoàn tất`, hoặc giao thất bại → `Đã hủy`. | Giao thành công cần giao dịch thu thành công. Với COD, ghi nhận người nhận đã trả đủ cho tài xế. Giao thất bại phải có lý do. Với trực tuyến đã thu thì mở luồng hoàn. Với COD lưu giao dịch ứng đã nhận để đối chiếu, việc giải quyết khoản ứng nằm ngoài ứng dụng. |
| `Hoàn tất` hoặc `Đã hủy` | Kết thúc luồng trạng thái. | `Hoàn tất` mở đánh giá cho chủ đơn. `Đã hủy` có thể phát sinh hoàn tiền trực tuyến theo SC16. |

Mỗi lần đổi trạng thái, khóa đầu đơn, kiểm tra lại trạng thái trước, cập nhật đầu đơn và thêm một dòng lịch sử `STTTrongDon` tiếp theo trong cùng giao dịch. Thời gian lịch sử không lùi và bước cuối khớp đầu đơn. Đăng ký giao, ghi nhận kết quả giao và ghi tiền ứng COD có thể nhập qua màn hình quản trị trước khi có tích hợp hãng giao hàng. [SC11–SC18](../report-final/phan-1a.md#đối-chiếu-sc01sc21)

**Thanh toán trực tuyến.** BE tạo lần thu mô phỏng `Đang chờ` với số tiền bằng `TongTienPhaiTra`. QTV chọn kết quả thử ở màn hình quản trị và FE khách lấy trạng thái đã ghi từ BE. Chỉ thử lại khi lần trước `Thất bại`. Xem [API thanh toán](api-contract.md#94-quản-trị-đơn-giao-hàng-và-thanh-toán).

**Hoàn tiền.** Với đơn trực tuyến đã hủy và đã thu thành công, QTV tra số còn phải hoàn bằng hàm 3B rồi tạo lần hoàn mô phỏng bằng số tiền thu gốc. BE gắn `MaGiaoDichGoc` và `MaQTV`, chỉ ghi kết quả khi QTV xác nhận qua API demo. Với COD giao thất bại, BE lưu lý do hủy và bảo toàn lịch sử ứng. Tài xế và đơn vị giao tự xử lý phần ứng bên ngoài.

## 4. Hợp đồng API mở rộng

Các đường dẫn trong bảng tính từ `/api/ban-hang`. Dùng tên trường theo lược đồ, ngày dạng `YYYY-MM-DD` và tiền nguyên đồng như v1. API danh sách đơn và đánh giá hỗ trợ phân trang. API lỗi dùng `{ "maLoi": ..., "thongBao": "..." }`. Dùng `400` cho dữ liệu sai, `401` cho phiên hết hạn, `403` cho thiếu quyền, `404` cho tài nguyên riêng không tìm thấy trong phạm vi người dùng và `409` khi giá, tình trạng bán hoặc trạng thái đơn đã thay đổi.

| Quyền | Endpoint đề xuất | Dữ liệu và hành vi chính |
|---|---|---|
| Công khai | `GET /thuc-don`, `GET /san-pham/:MaSanPham` | Nhận `TuKhoa`, `MaDanhMuc`. Trả sản phẩm, ảnh, phiên bản, giá, quy cách và đánh giá hiển thị. |
| Công khai / đã đăng nhập | `POST /auth/dang-ky`, `POST /auth/dang-nhap`, `POST /auth/dang-xuat`, `GET /me` | Đăng ký nhận tên đăng nhập, mật khẩu, họ tên, số điện thoại và email tùy chọn. Đăng nhập tạo phiên. `GET /me` trả hồ sơ công khai theo phiên và quyền. |
| Khách | `GET /dia-chi`, `POST /dia-chi`, `PUT /dia-chi/:MaDiaChi`, `DELETE /dia-chi/:MaDiaChi` | Quản lý nhãn địa chỉ, người nhận, số điện thoại, số nhà, đường, phường/xã và tỉnh/thành của khách hiện tại. |
| Khách | `GET /gio-hang`, `POST /gio-hang/dong`, `PATCH /gio-hang/dong/:STTDong`, `DELETE /gio-hang/dong/:STTDong` | Trả `MaGioHang`, dòng, nhóm topping và tiền hàng tạm tính. Thêm dòng nhận `MaPhienBan`, `SoLuong`, `GhiChuTuyChinh` và danh sách topping kèm tùy chọn. Sửa số lượng, ghi chú hoặc nhóm topping theo phạm vi giỏ của phiên. |
| Khách | `POST /don-hang/tinh-truoc`, `POST /don-hang` | Tính trước nhận `MaGioHang`, `MaDiaChi`, `PhuongThucTT`, `ChuoiMaSuDung` tùy chọn. Trả `MaXacNhanGia`, tổng và chi tiết tiền. Đặt đơn gửi lại `MaGioHang`, mã xác nhận giá và ghi chú giao hàng nếu có. Trả `201` với `MaDonHang`, trạng thái và tổng tiền khi tạo lần đầu, hoặc `200` với cùng đơn khi gửi lại. |
| Khách | `GET /don-hang`, `GET /don-hang/:MaDonHang`, `POST /don-hang/:MaDonHang/huy` | Trả đơn của phiên, tiền, trạng thái, chi tiết và lịch sử. Hủy nhận `LyDoHuy`. |
| Khách / QTV | `POST /don-hang/:MaDonHang/thanh-toan`, `GET /don-hang/:MaDonHang/thanh-toan`, `POST /admin/don-hang/:MaDonHang/giao-dich/:MaGiaoDich/ket-qua-demo` | Khách bắt đầu và xem thanh toán mô phỏng. QTV xác nhận kết quả thu hoặc hoàn ở môi trường demo. |
| Khách / QTV | `POST /don-hang/:MaDonHang/danh-gia`, `PATCH /admin/danh-gia/:MaDanhGia` | Khách gửi `STTDong`, `SoSao`, `NoiDung` tùy chọn. QTV cập nhật `TrangThai` hiển thị. Mỗi dòng được đánh giá một lần, sau khi đơn hoàn tất. |
| QTV | `GET /admin/don-hang`, `GET /admin/don-hang/:MaDonHang`, `POST /admin/don-hang/:MaDonHang/trang-thai` | Lọc đơn theo mã, trạng thái và thời gian. Lệnh chuyển nhận `TrangThaiDuKien`, `TrangThaiSau` và dữ liệu nghiệp vụ của bước, ví dụ lý do hủy hoặc xác nhận đã thu COD từ người nhận. |
| QTV | `PUT /admin/don-hang/:MaDonHang/giao-hang`, `POST /admin/don-hang/:MaDonHang/ung-cod`, `POST /admin/don-hang/:MaDonHang/hoan-tien` | Phân công `MaDonVi`, ghi `MaVanDon` nếu có, ghi nhận ứng COD hoặc yêu cầu hoàn. BE lấy số tiền từ đơn hoặc giao dịch gốc và trả trạng thái giao dịch. |
| QTV | `/admin/danh-muc`, `/admin/san-pham`, `/admin/ma-giam-gia`, `/admin/don-vi-giao-hang` | `GET` danh sách, `POST` tạo, `PUT /:ma` sửa. Quản lý ảnh và lớp con cùng sản phẩm. Cập nhật phạm vi mã cùng cấu hình mã. Dùng trạng thái ngừng hoạt động cho đối tượng có lịch sử theo SC20. CRUD phiên bản dùng A4–A7 hiện có. |

Khi đưa website vào sử dụng, áp quyền quản trị cho các route v1 xem thông tin khách hàng, chỉnh sửa phiên bản và truy xuất báo cáo. FE quản trị và FE thực đơn cần lần lượt gọi API phù hợp với quyền. Tách truy vấn đọc khỏi các thao tác thay đổi nhiều bảng. Tạo các SP nghiệp vụ riêng cho sửa giỏ, tạo đơn, chuyển trạng thái và thu/hoàn để khóa, kiểm tra và ghi nhất quán trong SQL Server. [Hợp đồng API v1](api-contract.md) · [Hợp đồng SQL](sql-contract.md)

## 5. Thứ tự triển khai và tiêu chí bàn giao

| Người thực hiện | Việc cần bàn giao |
|---|---|
| **3A · BE** | Seed mật khẩu demo và kiểm tra quyền. Viết API thực đơn, giỏ, địa chỉ, báo giá và đặt đơn. Từ DB, trả tổng khách phải trả và khoản ứng COD theo đúng vai trò. Ghi ứng, chuyển trạng thái, xác nhận thu/hoàn mô phỏng và tổng hợp báo cáo QTV. Khóa và kiểm tra lại trước mỗi thao tác ghi tiền hoặc chuyển trạng thái. |
| **3B · FE** | Dùng mock theo API contract để làm các màn hình. Ở checkout, hiện tiền hàng, giảm, phí giao và tổng từ BE. Ở trang QTV, cho chọn đơn vị đang hoạt động, hiện khoản tài xế cần ứng và nút xác nhận riêng. Hiện kết quả thanh toán mô phỏng và các số báo cáo do BE trả về. |
| **Người phụ trách DB** | Chỉnh ràng buộc số tiền, seed và kiểm thử theo changelog. Bàn giao bản dựng demo đã kiểm chứng trước khi BE bật thao tác ghi ứng COD. |

| Đợt | 3A và 3B triển khai | Tiêu chí chạy được |
|---|---|---|
| **1. Mua COD** | 3A làm đăng nhập, địa chỉ, giỏ, tính trước và SP tạo đơn. 3B nối thực đơn, giỏ, xác nhận và đơn của tôi. | Một khách chọn hai ly với bốn phần topping, chọn địa chỉ và đặt COD. FE nhận mã đơn, DB có đủ dòng chi tiết và lịch sử, gửi hai yêu cầu đồng thời vẫn chỉ có một đơn. |
| **2. Quản trị và giao hàng** | Thêm xử lý đơn, đơn vị giao, tiền ứng COD, mã giảm giá, đánh giá và phân quyền quản trị. | Chạy được trọn đơn COD tới `Hoàn tất` và thêm đánh giá. Đơn giao thất bại vào `Đã hủy`. Người khác không đọc được đơn. Hai khách tranh lượt cuối của mã thì chỉ một người dùng được. |
| **3. Thanh toán trực tuyến và báo cáo** | 3A làm thu và hoàn mô phỏng, truy vấn báo cáo. 3B nối phần thanh toán, nút xác nhận demo trên trang QTV và bộ lọc báo cáo. | Thử thu thất bại rồi thử lại, xác nhận lặp, hủy và hoàn theo lần thu gốc. Báo cáo tách doanh thu, phí giao, khoản ứng, thu và hoàn theo đúng mốc ngày. |
| **4. Kiểm thử tích hợp** | Chạy bộ test SQL hiện có và test FE → BE → DB cho các luồng mới. | CRUD phiên bản và báo cáo v1 vẫn chạy. Kiểm tra giá đổi sau khi tính trước, món ngừng bán, topping sai tỷ lệ, thiếu quyền hủy, chuyển trạng thái sai và thao tác qua phiên hết hạn. |

### Bàn giao tích hợp theo API contract v1.3

| Hạng mục | 3A · BE | 3B · FE và cách kiểm tra |
|---|---|---|
| Nút thao tác đơn | Tính `HanhDongChoPhep` theo vai trò và kiểm tra lại điều kiện ở endpoint ghi. Trả `CoTheXacNhanKetQuaDemo` trên giao dịch. | Bật nút theo dữ liệu BE. Thử mở cùng một đơn ở hai phiên, đổi trạng thái ở phiên thứ nhất rồi kiểm tra phiên thứ hai tải lại khi gặp `409/57007`. [API quản trị đơn](api-contract.md#94-quản-trị-đơn-giao-hàng-và-thanh-toán) |
| Hồ sơ và tài khoản | Thêm `PATCH /me`, danh sách tài khoản QTV và thao tác khóa/mở khóa. Thu hồi mọi phiên khi khóa. | Làm form hồ sơ và màn hình tài khoản. Thử khóa khi khách đang đăng nhập, kiểm tra phiên cũ bị từ chối và mở khóa yêu cầu đăng nhập lại. [API hồ sơ và tài khoản](api-contract.md#98-cập-nhật-hồ-sơ-và-khóa-tài-khoản) |
| Chi tiết báo cáo | Dùng cùng mốc ngày và điều kiện lọc cho API tổng và API chi tiết. | Bấm vào chỉ số để xem đúng các đơn hoặc giao dịch tạo nên số đó. Thử đơn đặt trước khoảng lọc nhưng hoàn tất trong khoảng lọc. [API chi tiết báo cáo](api-contract.md#99-chi-tiết-các-chỉ-số-báo-cáo) |
| Ứng COD trên DB | Bật thao tác ghi ứng sau khi nhận bản dựng SQL đã kiểm tra. Khi chưa có, bỏ `GhiUngCOD` khỏi danh sách thao tác và trả `503/57010` nếu gọi ghi ứng mới. | Dựng màn hình bằng mock, rồi kiểm tra trên DB đã bàn giao. Đơn mẫu `DH0001` giữ tổng 87.000đ và giao dịch ứng ghi 72.000đ. Thử gửi lặp và ghi khoản sai. [Changelog DB](../../../database/changelog.txt) |

Người phụ trách DB bàn giao bản dựng có schema, seed và kết quả test SC15–SC18, cùng xác nhận `DH0001` cho đúng hai số trên. 3A dùng bản dựng đó để kiểm thử API trước khi 3B chuyển từ mock sang BE. Các hạng mục trên là đặc tả để triển khai. [API contract v1.3](api-contract.md)
