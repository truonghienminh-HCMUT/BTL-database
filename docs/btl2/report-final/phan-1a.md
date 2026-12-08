# Triển khai cơ sở dữ liệu và trigger tính tiền

**CO2013 · BTL2 · Hệ thống quản lý cửa hàng cà phê trực tuyến B2C · Thành viên 1A**

## 1.1 Hiện thực lược đồ

Lược đồ được triển khai bằng T-SQL trên Microsoft SQL Server 2025 Standard Developer Edition. Trang sơ đồ quan hệ của `finale 3 2811.drawio` xác định các bảng và thuộc tính. EERD mô tả thực thể và liên kết, còn BTL1 (mục 1.2–1.4) cung cấp mô tả nghiệp vụ và các ràng buộc SC01–SC21.

Thiết kế có 22 bảng vật lý. Ba thực thể yếu là chi tiết giỏ, chi tiết đơn và lịch sử trạng thái. `LICH_SU_TRANG_THAI` dùng khóa chính `(MaDonHang, STTTrongDon)`. Thành phần `MaDonHang` đồng thời là khóa ngoại về đơn hàng. Số thứ tự bắt đầu từ 1 trong mỗi đơn, vì vậy hai đơn khác nhau có thể cùng có bản ghi số 1. Khi hệ thống ghi sự kiện, `MaNguoiDung` có thể để `NULL`.

Khóa ngoại ghép của đơn hàng bảo đảm chủ đơn trùng chủ giỏ. Khóa tương tự trong đánh giá bảo đảm người viết trùng chủ đơn. Chi tiết topping tham chiếu dòng cha trong cùng giỏ hoặc đơn qua khóa ghép. Một dòng topping mua riêng để trống dòng cha. Giao dịch hoàn tiền tham chiếu giao dịch gốc cùng đơn. FK ghép đối chiếu phương thức và `SoTienGiaoDichKyVong` trên đơn.

Các điều kiện một dòng như số lượng dương, giá dương, số sao, lý do hủy và thời gian hiệu lực mã dùng `CHECK`. `UNIQUE` bảo vệ tên đăng nhập, mã nhân sự, mã dùng giảm giá, giỏ nguồn và một đánh giá trên mỗi chi tiết. Chỉ mục duy nhất có lọc giới hạn giỏ hoạt động, các lần thu/hoàn chưa thất bại và sự kiện bắt đầu giao. Các kiểm tra liên bảng cần thiết được trình bày theo từng SC trong [bảng đối chiếu](#sc01-sc21).

Thông tin người nhận và đơn giá được chụp tại thời điểm đặt. Luồng cập nhật giá menu hoặc địa chỉ lưu của khách hàng vì thế có thể hoạt động độc lập với dữ liệu đơn đã phát sinh.

<a id="rang-buoc-lien-bang"></a>

### Ràng buộc liên bảng

Tám trigger liên bảng thuộc 1.1 kiểm tra quy cách phiên bản, chu trình danh mục, topping trong giỏ, chuỗi lịch sử, giao dịch hoàn gốc, đánh giá sau mua, mã giảm giá và giới hạn lượt. Một chỉ mục lọc chặn mã tham chiếu thanh toán bị trùng theo phương thức. Các điều kiện một dòng vẫn dùng CHECK. Không thay phần trigger chi tiết đơn của 2B. Các kiểm tra bổ sung và giới hạn xử lý nhiều bước được ghi trong [SC01–SC21](#sc01-sc21).

## 1.2 Dữ liệu mẫu

Seed nạp theo thứ tự khóa ngoại. Đầu đơn được ghi với tiền giảm bằng 0, chi tiết đồ uống và topping mua riêng được ghi trước topping mua kèm. Sau khi trigger tính tổng tiền hàng, dữ liệu mới ghi tiền giảm đã xác định. Lịch sử, thanh toán và đánh giá dùng số tiền và mốc trạng thái tương ứng của từng đơn.

| Bảng | Số dòng dự kiến | Bảng | Số dòng dự kiến |
|---|---:|---|---:|
| `NGUOI_DUNG` | 13 | `MA_GIAM_GIA` | 5 |
| `TAI_KHOAN` | 13 | `AP_DUNG_MA_GIAM_GIA` | 7 |
| `KHACH_HANG` | 9 | `DON_VI_GIAO_HANG` | 5 |
| `QUAN_TRI_VIEN` | 5 | `SDT_DON_VI_GIAO_HANG` | 6 |
| `DIA_CHI_NHAN_HANG` | 9 | `GIO_HANG` | 28 |
| `DANH_MUC` | 6 | `CHI_TIET_GIO_HANG` | 38 |
| `SAN_PHAM` | 13 | `DON_HANG` | 25 |
| `HINH_ANH_SAN_PHAM` | 13 | `CHI_TIET_DON_HANG` | 34 |
| `DO_UONG_PHA_CHE` | 8 | `LICH_SU_TRANG_THAI` | 112 |
| `TOPPING` | 5 | `GIAO_DICH_THANH_TOAN` | 26 |
| `PHIEN_BAN_SAN_PHAM` | 20 | `DANH_GIA` | 6 |

Dữ liệu có 6 trạng thái của đơn, hai loại giảm giá, thanh toán trực tuyến, COD ứng trước, đơn bị hủy trước và sau giao, giao dịch thất bại rồi thử lại, khoản hoàn thành công và khoản hoàn đang chờ. Đơn COD giao thất bại giữ giao dịch thu ứng thành công. Ở đơn COD hoàn tất, lịch sử ghi xác nhận khách đã nhận hàng và trả đủ cho tài xế. Danh sách ID cùng kết quả kỳ vọng cho các SP và hàm nằm trong [danh mục ca mẫu](#ca-du-lieu-mau).

## 2.2.2 Trigger tính thuộc tính suy diễn

Ba giá trị tiền được lưu để truy vấn danh sách và thống kê có thể dùng chung kết quả. Trigger tính theo thứ tự sau.

| Bước | Cột | Công thức |
|---|---|---|
| 1 | `CHI_TIET_DON_HANG.ThanhTien` | Số lượng × đơn giá lúc đặt |
| 2 | `DON_HANG.TongTienHang` | Tổng thành tiền của tất cả dòng, gồm cả topping |
| 3 | `DON_HANG.TongTienPhaiTra` | Tổng tiền hàng + phí giao − tiền giảm |

`trg_CTDH_TinhTien` chạy sau `INSERT`, `UPDATE` và `DELETE` trên chi tiết. Trigger lấy hợp các mã đơn trong `inserted` và `deleted`, tính thành tiền cho dòng mới hoặc sửa rồi cộng lại các đơn bị tác động. Khi di chuyển một dòng, đơn nguồn và đích đều được tính lại. Đơn mất dòng cuối có tiền hàng 0 ở bước dựng đơn, còn tiền giảm đang áp dụng phải thỏa `CHECK` của đầu đơn.

`trg_DH_TinhPhaiTra` tính lại tổng hàng từ chi tiết và tổng phải trả khi ghi đầu đơn mới hoặc khi thay đổi phí giao, tiền giảm hoặc các cột tổng. Lần ghi hợp lệ do trigger chi tiết tạo ra không phát sinh cập nhật thừa vì có điều kiện so sánh; có chặn đệ quy trực tiếp. Cả hai trigger xử lý theo tập dòng. Cập nhật đầu đơn và chi tiết nằm trong cùng giao dịch của câu lệnh gây kích hoạt.

Ví dụ `DH0001` có tiền hàng 80.000đ từ hai ly 35.000đ và hai phần topping 5.000đ. Phí giao 15.000đ và mã giảm 8.000đ cho số phải trả 87.000đ. SQL trình diễn dùng đơn thử để đổi số lượng, xóa topping và đổi giá hiện tại. Khi thử đặt tiền giảm vượt tổng hàng, `CHECK` của đơn chặn thao tác.

## Kiểm thử và trình diễn

Bộ kiểm thử gồm kiểm tra cấu trúc và khóa lịch sử, các ca lỗi khai báo, đối chiếu seed, thử trigger trên nhiều dòng và xác minh việc hoàn tác dữ liệu thử. Kịch bản `demo-1a.sql` in các giá trị thực tế để đối chiếu [kết quả dự kiến](#kich-ban-demo).

Bộ kiểm thử đã chạy trên SQL Server 2025 ngày 28/11/2026 lúc 21:55 (UTC+7): DDL00–34, SEED01–13, CT01–08, DH01–05 và SEM1–13 đều PASS (74 mục được đánh số); dòng cuối PASS 1A. Hai cảnh báo NULL khi tổng hợp không làm dừng bộ test. [Log thực thi](../test-results-1a.txt) lưu kết quả thực tế. Logic SQL được giữ nguyên; tên database mặc định đã được chuẩn hóa. Gói bàn giao và demo SQL chưa được chạy lại; test tích hợp thực hiện khi đủ phần của nhóm. Xem [bàn giao và tích hợp](#ban-giao).


<a id="ca-du-lieu-mau"></a>

## Ca dữ liệu mẫu

Dữ liệu đều giả lập. Ví dụ sử dụng ngày cố định 2025–2026 để thuận tiện tái lập. Mã dưới đây có mặt sau khi nạp `database/seed/seed_data.sql`.

### Danh mục và phiên bản

| Ca | Mã mẫu | Dùng cho |
|---|---|---|
| Danh mục cha có hai danh mục con | `DM001` Cà phê → `DM002` Cà phê pha phin và `DM003` Cà phê espresso | Lọc danh mục cha trong SP danh sách |
| Phiên bản đã bán | `PB002` thuộc `SP001`, có trong `DH0006` và các đơn 2026 | SP xóa bị chặn. `DH0006` giữ giá lúc đặt 42.000đ, giá hiện tại 45.000đ |
| Phiên bản chỉ có trong giỏ đang hoạt động | `PB006` trong `GH0026` | SP xóa bị chặn |
| Phiên bản chưa dùng, có phiên bản khác cùng sản phẩm | `PB004`, cùng sản phẩm `SP002` với `PB003` | SP xóa được nếu thỏa các điều kiện của 2A |
| Phiên bản cuối cùng dù chưa dùng | `PB017` là phiên bản duy nhất của `SP012` | SP xóa bị chặn |
| Sản phẩm ngừng kinh doanh | `SP008` Cold brew cam | Thử thêm phiên bản bị chặn theo thiết kế 2A |
| Topping và đồ uống | `PB014` là topping, `PB001` là đồ uống | SC04, SC21 và phép tính tiền |
| Topping mua kèm và mua riêng | `DH0001` dòng 2 mua kèm dòng 1. `DH0002` dòng 2 mua riêng. `DH0005` mua 4 phần cho 2 ly | SC21 và thống kê |
| Người dùng kiêm hai vai trò | `ND009` | Có cả hồ sơ khách và QTV |
| Hai hồ sơ địa chỉ cùng vị trí thực tế | `DC001` và `DC002` | Hai khách lưu địa chỉ tại cùng công ty |

### Đơn hàng và thanh toán

| Đơn | Tiền phải trả | Hồ sơ nghiệp vụ |
|---|---:|---|
| `DH0001` | 87.000đ | Hoàn tất COD, 80.000đ tiền hàng + 15.000đ phí − 8.000đ từ `GG001`. Ứng COD thành công 72.000đ. |
| `DH0002` | 155.000đ | Đã hủy sau giao thất bại, thu trực tuyến thành công và đã hoàn đủ. Ca hàm hoàn tiền dự kiến trả 0. |
| `DH0003` | 113.000đ | Đã hủy, thu trực tuyến thành công và chưa khởi tạo hoàn. Hàm hoàn tiền dự kiến trả 113.000. |
| `DH0004` | 160.000đ | Đã hủy, thu trực tuyến thành công, từng hoàn thất bại và lần sau đang chờ. Mã dự kiến theo Blueprint là −3. |
| `DH0005` | 88.000đ | COD giao thất bại, giữ tiền ứng. Hàm hoàn tiền dự kiến trả 0. |
| `DH0006` | 105.000đ | Hoàn tất năm 2025, thu trực tuyến lần đầu thất bại rồi thu lại thành công. |
| `DH0007` | 88.000đ | Chờ xác nhận, có lần thu trực tuyến đang chờ. |
| `DH0008` | 60.000đ | Đã xác nhận, COD chưa ứng. |
| `DH0009` | 69.000đ | Đang chuẩn bị, COD đã phân công đối tác và chưa nhận ứng. |
| `DH0010` | 129.000đ | Đang giao sau khi đã thu trực tuyến. |
| `DH0011` | 54.000đ | Khách tự hủy khi Chờ xác nhận. Có lý do và 2 dòng lịch sử. |
| `DH0012` | 1.240.000đ | Hoàn tất, dùng mã giảm số tiền `GG002`. Tiền hàng 1.260.000đ, giảm 50.000đ, phí 30.000đ. |

Với COD, giao dịch thu thể hiện khoản tài xế ứng cho cửa hàng trước khi bàn giao. Xác nhận khách đã trả đủ cho tài xế nằm trong ghi chú lịch sử của đơn COD Hoàn tất.

### Xếp hạng theo ngưỡng gợi ý trong Blueprint

| Khách | Đơn Hoàn tất trong 2026 | Tổng phải trả | Kết quả dự kiến |
|---|---:|---:|---|
| `ND001` | 10 | 4.260.000đ | Vàng |
| `ND002` | 1 | 1.240.000đ | Bạc |
| `ND003` | 1 | 87.000đ | Đồng |
| `ND004` | 3 | 221.000đ | Đồng trước ưu tiên. Mua tháng 6, 7, 8 liên tiếp nên nâng lên Bạc. |
| `ND008` | 0 | 0đ | Chưa có đơn |

2C đối chiếu ngưỡng và quy tắc nâng hạng sau khi chốt hàm. 3B đối chiếu mã trả về của hàm hoàn tiền với hợp đồng SQL.

<a id="sc01-sc21"></a>

## Đối chiếu SC01–SC21

Cột giữa liệt kê cơ chế đã khai báo trên SQL Server hoặc do các trigger của 1A thực hiện. Các điều kiện liên bảng còn lại được ghi theo luồng nghiệp vụ của BTL1. Dữ liệu mẫu có kiểm tra riêng bằng truy vấn trong `seed_data.test.sql`.

| Mã | CSDL của 1A | Luồng kiểm tra và xử lý nghiệp vụ |
|---|---|---|
| SC01 · Quyền và dữ liệu của mình | FK về `KHACH_HANG`, `QUAN_TRI_VIEN` và `NGUOI_DUNG`. Trạng thái tài khoản và quyền có `CHECK`. `TAI_KHOAN.MaNguoiDung` duy nhất, bắt buộc. | Dịch vụ xác thực tài khoản hoạt động, quyền QTV còn hiệu lực và đối chiếu định danh phiên với chủ dữ liệu. Tạo người dùng, tài khoản và ít nhất một lớp con trong một giao dịch. |
| SC02 · Giỏ hoạt động | `UX_GIO_HANG_MotGioHoatDong` giữ tối đa một giỏ hoạt động mỗi khách. FK và `UNIQUE` trên giỏ nguồn của đơn ngăn dùng cùng giỏ cho hai đơn. | Mở giỏ và sửa hoặc chuyển giỏ trong giao dịch, kiểm tra trạng thái hiện tại là `Đang hoạt động`. |
| SC03 · Tạo đơn | FK ghép `(MaGioHang, MaKhachHang)` đảm bảo đơn cùng chủ giỏ. `CHECK` số lượng nguyên dương ở cả hai bảng chi tiết. | Kiểm tra giỏ hoạt động có chi tiết, sản phẩm còn kinh doanh và phiên bản còn bán. Trong cùng giao dịch, chụp giá/địa chỉ, sao chép dòng, topping và ghi chú, áp mã, ghi lịch sử bước 1 rồi chuyển giỏ thành đơn. Kết thúc giao dịch với ít nhất một dòng. |
| SC04 · Quy cách phiên bản | `CHECK` chỉ cho số dương và tối đa một trong hai cột có giá trị; `trg_PB_QuyCach` kiểm tra kiểu sản phẩm khi ghi phiên bản. | SP 2.1 của 2A xác định sản phẩm là đồ uống hay topping. Đồ uống phải có dung tích và bỏ trống khối lượng, topping bỏ trống dung tích và khối lượng có thể `NULL`. Tạo lớp cha và đúng một lớp con trong cùng giao dịch. |
| SC05 · Phân cấp danh mục | FK tự tham chiếu bảo đảm danh mục cha tồn tại, `CHECK` chặn tự làm cha; `trg_DM_KhongChuTrinh` chặn chu trình nhiều cấp. | Luồng đổi danh mục cha duyệt chuỗi tổ tiên để cấm chu trình qua nhiều nút. Bộ test seed kiểm tra khả năng đi từ nút gốc tới mọi danh mục. |
| SC06 · Giữ dữ liệu lúc mua | `DonGiaLucDat` và các cột người nhận nằm trên đơn/chi tiết. Trigger chỉ dùng giá trên chi tiết đơn. | Luồng đặt chụp giá và địa chỉ. Khách muốn đổi đơn đã đặt xử lý theo điều kiện hủy và tạo đơn mới. |
| SC07 · Giá và tổng tiền | `CHECK` giá dương, phí và giảm không âm, giảm không quá tiền hàng, tiền phải trả dương khi có chi tiết. Hai trigger tính `ThanhTien`, `TongTienHang` và `TongTienPhaiTra`, kể cả khi nhập tổng sai trực tiếp (nếu DML vượt qua CHECK/FK). | Ghi đơn bằng một giao dịch đầy đủ. Đầu đơn đang dựng có thể có tổng hàng bằng 0. Kiểm tra điều kiện đặt hàng khi hoàn tất giao dịch, gồm có ít nhất một chi tiết. |
| SC08 · Hiệu lực mã | `CHECK` mốc bắt đầu trước mốc kết thúc và giá trị đơn tối thiểu không âm. FK của đơn xác thực mã tồn tại; `trg_DH_MaGiamGia` kiểm tra hiệu lực và ngưỡng khi ghi khoản giảm dương đã tính. | Trước khi áp mã, kiểm tra mã hoạt động, thời điểm đặt trong hiệu lực và tiền hàng trước giảm đạt ngưỡng. Seed kiểm tra mốc kết thúc theo khoảng nửa mở, các ca mẫu nằm hẳn trong khoảng. |
| SC09 · Phạm vi và công thức giảm | PK/FK trong `AP_DUNG_MA_GIAM_GIA`. `CHECK` số tiền cấu hình theo đồng hoặc tỷ lệ trong `(0, 100]` có trần dương. `CHECK` buộc khoản giảm dương phải có mã; `trg_DH_MaGiamGia` kiểm tra công thức và phạm vi khi ghi khoản giảm dương. | Dịch vụ kiểm tra toàn bộ sản phẩm trong phạm vi, tính giảm theo loại và làm tròn đồng. Cấu hình giảm số tiền phải thỏa trần tổng hàng. Ca mẫu tránh trường hợp cấu hình vượt tiền hàng. |
| SC10 · Giới hạn lượt dùng | `CHECK` giới hạn dương. Mỗi đơn tham chiếu tối đa một mã; `trg_DH_MaGiamGia` và `trg_MGG_GioiHan` kiểm tra số lượt chưa hủy khi đổi đơn/giới hạn. | Trong giao dịch giữ khóa mã, đếm đơn sử dụng mã chưa hủy, kiểm tra giới hạn và giữ lượt. Khi hủy, trạng thái mới loại đơn khỏi số lượt. |
| SC11 · Chuyển trạng thái | `CHECK` sáu trạng thái của đơn. `CK_LICH_SU_TRANG_THAI_Buoc` chỉ cho cặp hợp lệ từ Chờ xác nhận → Đã xác nhận → Đang chuẩn bị → Đang giao → Hoàn tất và các nhánh hủy tương ứng. | Luồng đổi trạng thái áp điều kiện hủy/giao, kiểm tra trạng thái trước trên đơn và chặn chuyển tiếp sau Hoàn tất/Đã hủy. |
| SC12 · Quyền hủy | `CHECK` đơn Đã hủy có lý do khác rỗng. | Khách chỉ hủy đơn mình đang Chờ xác nhận khi chưa thu thành công và không có lần thu chờ. QTV hủy trước chuẩn bị khi không có lần thu chờ. Hệ thống ghi hủy khi giao thất bại. Hoàn trực tuyến hoặc giữ ứng COD theo SC16. |
| SC13 · Lịch sử trạng thái | PK ghép `(MaDonHang, STTTrongDon)`, FK tới đơn và FK người thực hiện cho phép `NULL`. `CHECK` bước 1 với trước `NULL`, sau `Chờ xác nhận`; `trg_LSTT_Chuoi` kiểm tra các bản ghi hiện có nối đúng, không đứt bước. | Khi đổi trạng thái, khóa đầu đơn và ghi một sự kiện tiếp theo trong cùng giao dịch. Kiểm tra STT liên tiếp, trạng thái nối đúng, bản ghi cuối khớp đầu đơn và người thực hiện có quyền. |
| SC14 · Trật tự thời gian | `CHECK` thời điểm hoàn tất giao dịch nếu có không trước khởi tạo; `trg_LSTT_Chuoi` kiểm tra mốc lịch sử khi ghi lịch sử. | Mốc lịch sử không trước lúc đặt và không giảm theo STT. Tìm mốc xác nhận, bàn giao, kết thúc giao trong lịch sử. Hủy trước giao sẽ thiếu mốc bàn giao/kết thúc. |
| SC15 · Thu tiền | FK ghép `(MaDonHang, PhuongThuc, SoTien)` giữ đúng phương thức và `SoTienGiaoDichKyVong`: COD bằng tiền món sau giảm, trực tuyến bằng tổng phải trả. Chỉ mục lọc giữ tối đa một lần thu ở `Đang chờ` hoặc `Thành công` cho mỗi đơn. Chỉ mục duy nhất có lọc chặn trùng mã đối tác trong cùng phương thức. | Kiểm tra điều kiện trạng thái, chỉ thử lại sau thất bại, cập nhật kết quả lặp theo giao dịch đã có. Mô hình COD ghi nhận khoản tài xế ứng khi đang chuẩn bị và đã phân công. |
| SC16 · Hoàn tiền | `CHECK` chỉ cho hoàn trực tuyến, có giao dịch gốc và QTV. FK ghép buộc giao dịch gốc cùng đơn, còn tiền và phương thức khớp với đơn. Chỉ mục lọc giữ tối đa một lần hoàn đang chờ hoặc thành công cho mỗi giao dịch gốc. `trg_GD_HoanGoc` kiểm tra giao dịch gốc thành công, đơn đã hủy và thời điểm hoàn. | Kiểm tra đơn đã hủy, giao dịch gốc là thu trực tuyến thành công, hoàn đủ qua kênh gốc và chỉ thử lại sau thất bại. COD giao thất bại giữ lần thu ứng thành công. |
| SC17 · Bắt đầu giao | FK đơn vị giao hàng và `CHECK` đơn đang giao/hoàn tất có đơn vị. Mã vận đơn chỉ ghi khi đã phân công. | Xác nhận đơn đang chuẩn bị, đơn vị hoạt động, chưa từng bàn giao và đã thu trực tuyến hoặc nhận đủ ứng COD trước khi ghi nhận bàn giao. |
| SC18 · Kết quả giao | Chỉ mục `UX_LICH_SU_TRANG_THAI_MotLanGiao` giới hạn một sự kiện `Đang giao` mỗi đơn. `CHECK` cặp trạng thái và lý do hủy hỗ trợ ghi kết quả. | Xác nhận đã giao thành công và có lần thu thành công. COD cần xác nhận người nhận đã trả đủ cho tài xế trong ghi nhận kết quả giao. Giao thất bại chuyển sang hủy và xử lý tiền theo SC16. |
| SC19 · Đánh giá sau mua | FK ghép với chi tiết, FK ghép với chủ đơn, `UNIQUE` một đánh giá/chi tiết và `CHECK` sao từ 1 đến 5; `trg_DG_SauMua` kiểm tra đơn đã hoàn tất và thời điểm khi ghi đánh giá. | Chỉ nhận đánh giá sau thời điểm Hoàn tất. Khi ẩn cập nhật trạng thái và giữ liên kết. |
| SC20 · Bảo toàn lịch sử | `NO ACTION` bảo vệ các bản ghi còn tham chiếu. Không khai báo xóa dây chuyền. | SP xóa phiên bản của 2A giải thích các ca cấm xóa, kể cả phiên bản cuối. Luồng quản trị khóa hoặc ngừng hoạt động đối tượng đã có lịch sử. |
| SC21 · Topping mua kèm | FK ghép cùng giỏ/đơn và `CHECK` cấm tự trỏ. Topping mua riêng có `STTDongMuaKem = NULL`. Trigger của 1A cộng giá từng dòng đúng một lần; `trg_CTGH_MuaKem` kiểm tra loại và bội số khi ghi chi tiết giỏ. | Trigger 2.2.1 của 2B kiểm tra loại và bội số trên chi tiết đơn. Với giỏ hoạt động, luồng sửa số ly cập nhật topping theo tỷ lệ và xóa dòng kèm trước khi xóa dòng chính. |

Các điều kiện một dòng dùng `CHECK`, khóa và chỉ mục lọc. Ràng buộc toàn phần ở chiều cha như mỗi mã có ít nhất một sản phẩm, mỗi đơn có dòng và lịch sử, mỗi sản phẩm có phiên bản hoặc lớp con đúng loại cần kiểm tra ở bước ghi nghiệp vụ. Các luồng tạo đơn, giao nhận và thanh toán trên đây là cơ chế cần dùng để duy trì BTL1 khi triển khai những luồng đó.

### Phạm vi thực thi ràng buộc

Các trigger kiểm tra phía DML được nêu, không phải chứng minh toàn bộ SC đã được thực thi ở mọi đường ghi. SC01 cần định danh phiên và quyền thực tế; SC02/03 cần giao dịch tạo/sửa giỏ và đặt đơn; SC06 cần ngăn sửa bản chụp đã chốt; SC08/09 cần kiểm tra cả lúc chốt đơn (khoản 0 tạm và việc thay đổi dòng trước khi ghi lại giảm); SC11–14 cần thao tác cập nhật đầu đơn/lịch sử nguyên tử, bảo đảm có lịch sử và bản ghi cuối trùng trạng thái; SC15–18 cần luồng thu/hủy/giao/hoàn và xác nhận COD; SC19 cần bảo toàn trạng thái lịch sử; SC20 cần quyền và bảo toàn dữ liệu; SC21 cần trigger chi tiết đơn của 2B và luồng chỉnh sửa giỏ. Kiểm tra chiều ngược khi đổi loại sản phẩm/phiên bản và tính tham gia toàn phần cũng cần thao tác nghiệp vụ. Không tuyên bố tất cả SC đã được bảo đảm chỉ nhờ bộ test seed hoặc trigger bổ sung.

<a id="kich-ban-demo"></a>

## Kịch bản demo

Phần mở đầu dựng database, sau đó trở lại ở mục trigger 2.2.2 trong buổi demo chung. Thời lượng dự kiến 2–3 phút cho phần nói và thao tác của 1A.

| Thứ tự | Thao tác trong SSMS | Nội dung nói và kết quả dự kiến |
|---|---|---|
| 1 | Chạy `run_1a.sql` với một tên database mới, hoặc `run_all_standalone.sql` sau khi ghép đầy đủ và tạo bản gộp theo README. Mở bảng số dòng và tab Messages. | “Gói tạo đủ 22 bảng, cài trigger rồi mới nạp dữ liệu. Mỗi bảng có ít nhất 5 dòng mẫu.” Cho xem nhóm PASS nếu bộ test chạy hết. |
| 2 | Mở `demo-1a.sql` trên database vừa dựng, chạy F5. Xem kết quả đầu từ `DH0001`. | “Đơn này mua hai ly giá 35.000đ và hai phần topping giá 5.000đ. Tiền hàng 80.000đ, phí giao 15.000đ và giảm 8.000đ nên phải trả 87.000đ. Giao dịch thu COD là khoản tài xế đã ứng.” |
| 3 | Xem kết quả chi tiết của `DH-DEMO-1A` và bảng bốn thao tác. | “Trigger xử lý cả tập dòng được sửa. Sửa lên ba ly và ba phần thì tiền hàng thành 120.000đ. Bỏ dòng topping thì còn 105.000đ. Đổi giá trên menu, đơn vẫn dùng giá lúc đặt.” |
| 4 | Xem result set báo lỗi từ câu lệnh thử giảm quá tổng tiền hàng. | “Đây là quy tắc trên một dòng, nên CHECK của đơn chặn ngay.” Kỳ vọng lỗi 547 với `CK_DON_HANG_Tien`. |

### Bảng đối chiếu trigger

| Bước | Tiền hàng | Phải trả |
|---|---:|---:|
| Hai ly và hai phần topping | 80.000đ | 87.000đ |
| Ba ly và ba phần topping | 120.000đ | 123.000đ |
| Xóa topping | 105.000đ | 109.500đ |
| Tăng giá bán hiện tại | 105.000đ | 109.500đ |

Script dùng đơn thử trong giao dịch có rollback. Phí giao giữ nguyên; sau mỗi lần sửa chi tiết đơn thử, SQL demo tính lại mức giảm 10% (8.000đ → 12.000đ → 10.500đ) trong cùng giao dịch. Đây là đơn thử rollback, không phải chức năng sửa đơn đã đặt.

### Câu hỏi thường gặp

- **Vì sao khóa lịch sử có hai cột?** STT là khóa bộ phận, chỉ duy nhất trong một đơn. Mã đơn vừa tham gia PK vừa là FK tới đơn chủ.
- **Vì sao lấy cả `inserted` và `deleted`?** Sau chuyển dòng sang đơn mới, đơn nguồn chỉ xuất hiện trong `deleted`. Cả hai đơn phải được tính lại.
- **Vì sao giữ số tiền thu COD ở đơn bị hủy do giao thất bại?** Cửa hàng đã nhận tiền ứng từ tài xế trước khi giao. Giao thất bại vẫn giữ khoản ứng theo SC16.
- **Vì sao kiểm thử trên đơn chưa có thanh toán?** Khi đã có giao dịch, FK giữ tổng phải trả khớp số tiền thu. Đơn thử tách riêng để quan sát các bước tính lại.

### Mã lỗi và kiểm thử

| Kiểm tra | Vị trí / mã lỗi | Phạm vi |
|---|---|---|
| Tính lại khi ghi tổng tiền sai | `trg_DH_TinhPhaiTra`, SEM11 | DML qua CHECK/FK; không thay đổi tiền đã bị FK khóa |
| Duy nhất mã tham chiếu theo phương thức | `UX_GIAO_DICH_THANH_TOAN_ThamChieu`, SEM10 | Mã không NULL; giả định một không gian mã trên mỗi phương thức. Nếu nhiều nhà cung cấp phải chốt thêm mã nhà cung cấp. |
| Quy cách theo loại sản phẩm | `trg_PB_QuyCach`, 51601, SEM1–2 | Ghi phiên bản |
| Chu trình danh mục | `trg_DM_KhongChuTrinh`, 51602, SEM3 | Ghi danh mục |
| Topping trong giỏ | `trg_CTGH_MuaKem`, 51603, SEM4–5 | Ghi chi tiết giỏ, gồm thay đổi dòng cha; cập nhật cùng câu lệnh khi thay đổi số phần/ly |
| Chuỗi lịch sử và thời gian | `trg_LSTT_Chuoi`, 51604, SEM6–7 | Ghi/xóa lịch sử hiện có; không tự đồng bộ trạng thái đầu đơn |
| Hoàn gốc hợp lệ | `trg_GD_HoanGoc`, 51605, SEM8 | Ghi/xóa giao dịch, kiểm tra hoàn sau hủy và thu thành công |
| Đánh giá sau mua | `trg_DG_SauMua`, 51606, SEM9 | Ghi đánh giá |
| Giới hạn lượt mã | `trg_DH_MaGiamGia`, `trg_MGG_GioiHan`, 51607, SEM13 | Ghi đơn và cập nhật giới hạn |
| Hiệu lực/công thức/phạm vi mã | `trg_DH_MaGiamGia`, 51608, SEM12 | Ghi khoản giảm dương đã tính; không áp hồi tố lên đơn cũ chỉ vì đổi cấu hình mã |
| Demo tính lại giảm 10% | `demo-1a.sql` | 87.000 → 123.000 → 109.500 → 109.500 đồng |

<a id="ban-giao"></a>

## Bàn giao và tích hợp

### Đối chiếu các điểm khác nhau giữa tài liệu

| Vấn đề | Nội dung nguồn | Cách xử lý trong BTL2 |
|---|---|---|
| Khóa lịch sử trạng thái | BTL1 (mục 1.3.4, 3.2.15), bảng Mapping trang 2 và các trang thuyết minh EERD còn ghi PK `MaLichSu`. Blueprint đổi thành `(MaDonHang, MaLichSu)` và bỏ STT. Sơ đồ quan hệ trang 1 và chốt mới dùng STT. | `LICH_SU_TRANG_THAI` là thực thể yếu của `DON_HANG`. Bỏ `MaLichSu`, dùng PK `(MaDonHang, STTTrongDon)`. Người thực hiện có thể `NULL`. Báo cáo BTL2 tính 12 thực thể mạnh và 3 thực thể yếu, tổng 22 bảng vật lý và 19 bảng theo cách đếm của BTL1. |
| Tên thuộc tính và giao hàng | Ghi chú trang 2–3 của EERD còn nhắc mã SKU và thực thể LƯỢT GIAO HÀNG. Trang sơ đồ hiện tại và sơ đồ quan hệ có `MaDonVi` và `MaVanDon` trong `DON_HANG`. | Bám 22 bảng của trang sơ đồ. Ghi thông tin đơn vị và vận đơn trực tiếp trên đơn, xác định mốc giao qua lịch sử. Mỗi đơn tối đa một lần giao theo SC18. |
| Ba thuộc tính suy diễn | BTL1 (mục 3.1.1) và Mapping mô tả tính qua truy vấn. Mục 2.2.2 và Blueprint chọn lưu để trigger tự đồng bộ. | Thêm `ThanhTien` ở chi tiết, `TongTienHang` và `TongTienPhaiTra` ở đơn. Số lượt dùng mã vẫn được tính từ các đơn chưa hủy. |
| Khóa về chủ giỏ và chủ đơn | Mũi tên trên sơ đồ vẽ từng tham chiếu đơn giản. BTL1 (mục 3.5) nói dùng FK ghép để giữ cùng chủ giỏ và chủ đánh giá. | Dùng FK ghép trên các cột đã có, kèm khóa tham chiếu `UNIQUE`. Giữ `UNIQUE` giỏ nguồn và cặp dòng được đánh giá. |
| Giao dịch cùng đơn, cùng số tiền | Sơ đồ vẽ FK tới mã đơn và mã thu gốc. SC15–SC16 yêu cầu đúng đơn, phương thức và số tiền. | Dùng FK ghép theo `(MaDonHang, PhuongThuc, SoTien)` tới đơn và `(MaDonHang, MaGiaoDichGoc)` tới giao dịch gốc. FK giữ số tiền giao dịch khớp với phương thức. Trigger đầu đơn chặn sửa các khoản tiền của đơn COD đã có giao dịch. |
| Toàn vẹn khi dựng đầu đơn | SC07 yêu cầu tổng phải trả dương. Khi khởi tạo, cần ghi đầu đơn trước để FK của chi tiết có bản ghi chủ. | `CHECK` bảo đảm tổng phải trả dương khi tiền hàng đã dương. Đầu đơn tạm có tổng hàng 0 trong giao dịch dựng đơn. Kiểm tra có ít nhất một dòng khi hoàn tất quy trình đặt. Trigger đầu đơn chạy cả `INSERT` để ghi đúng tổng tạm có phí giao. |
| Số dòng mẫu | Blueprint gợi ý 4 topping, 3 QTV riêng và 1 người kiêm nhiệm, khoảng 12 đơn. Đề yêu cầu ít nhất 5 dòng mỗi bảng, còn ngưỡng Vàng gợi ý cần 10 đơn Hoàn tất của một khách. | Tăng lên 5 topping, 4 QTV riêng và 1 người kiêm nhiệm. Dùng 25 đơn để vừa đủ 10 đơn Vàng vừa có các ca hạng, hủy, COD, trực tuyến và sáu trạng thái. |
| Chuỗi SQL và độ dài | Tài liệu dùng mô tả trạng thái và ví dụ ảnh, chưa cung cấp miền giá trị hoặc độ dài cho mọi cột. | Dùng chuỗi tiếng Việt và công bố miền giá trị, kiểu, độ dài trong hợp đồng. 2C đồng bộ tham số trước khi ghép. |

Minh họa mang 87.000đ được giữ với hai ly 35.000đ, hai phần topping 5.000đ, giảm 8.000đ và phí 15.000đ. Các ID phiên bản trong mockup là ví dụ trình bày. Mã để chạy thật lấy từ [danh mục ca mẫu](#ca-du-lieu-mau).

### Công việc còn phụ thuộc các vai khác

| Vai | Phần cần có để ghép và xác nhận |
|---|---|
| 2A | Ba SP thêm/sửa/xóa phiên bản. Đối chiếu kiểu tham số, tên phiên bản, trạng thái, ca đã bán/chỉ trong giỏ/chưa dùng/cuối cùng và hành vi FK. |
| 2B | Trigger SC21 trước seed, SP thống kê sau seed và test. Kiểm tra hai trigger trên chi tiết chạy tương thích với cập nhật `ThanhTien` và thứ tự kích hoạt thực tế. |
| 2C | Hợp đồng SQL, hàm hạng khách, ngưỡng áp dụng, duyệt SQL và runner test chung có include bộ test 1A. |
| 3A | SP danh sách, hợp đồng API, backend và kiểm tra ứng dụng kết nối database thật. |
| 3B | Hàm số tiền còn phải hoàn, frontend, các thao tác và hình minh họa demo chung. |
| Cả nhóm | Năm file đóng góp còn lại và kết quả kiểm thử tích hợp để 1A ghép báo cáo, chốt kịch bản demo. |

### Kiểm tra tiếp khi tích hợp

- Chạy demo trên CSDL 1A đã dựng và lưu kết quả; dự kiến 87.000 → 123.000 → 109.500 → 109.500 đồng và lỗi CHECK 547 ở ca âm.
- Sau khi có trigger SC21 của 2B, kiểm tra seed và các ca ghi nhiều dòng cùng trigger tính tiền; tránh thay đổi tên cột hoặc kiểu dữ liệu.
- Kiểm tra đồng thời khi hai phiên sửa các dòng của cùng một đơn chưa thanh toán; nếu deadlock, thử lại toàn bộ giao dịch.
- Khi đủ các file nhóm, tạo `run_all_standalone.sql` theo README, chạy test chung và demo ứng dụng.
- Các quy tắc quyền người dùng, tạo đơn, đổi trạng thái, giao hàng và thanh toán nhiều bước vẫn cần cơ chế kiểm tra nguyên tử ở luồng nghiệp vụ. Không coi 74 mục PASS là bằng chứng cho mọi trường hợp SC01–SC21.

## Tài liệu đối chiếu

- Đề `Assignment_2_Database_Systems_English.docx (1).pdf`, mục 1 và 2.2.2.
- Blueprint 6 vai, mục phân công, 1.1, 1.2, 2.2.2 và thứ tự chạy `run_all.sql`.
- `EERD(1).drawio`, trang sơ đồ. `finale 3 2811.drawio`, trang sơ đồ quan hệ.
- Báo cáo BTL1 `2453015_2452112_2452771_2453001_2453206_2453128(1).pdf`, mục 1.2–1.4, 2.3, 3.1–3.7.
- Slide `4A_SQL.pdf`, trang 15–24 và 98–104. Slide `4B_AdvancedSQL.pdf`, trang 25–30, 38–49 và 51–54.
- Tài liệu xử lý trigger khi DML tác động nhiều dòng. [Microsoft Learn](https://learn.microsoft.com/en-us/sql/relational-databases/triggers/create-dml-triggers-to-handle-multiple-rows-of-data?view=sql-server-ver17)
- Tài liệu cú pháp chỉ mục có lọc. [Microsoft Learn](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-index-transact-sql?view=sql-server-ver17)
