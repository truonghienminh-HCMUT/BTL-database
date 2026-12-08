# **BTL2 CO2013 – Bản xem trước kết quả cuối (blueprint 6 vai)**

Nov 22, 2026 · @Minh

## **Đọc phần này trước**

Tài liệu này cho cả nhóm thấy bài nộp BTL2 cuối cùng sẽ gồm những gì, ai làm phần nào và phải làm theo quy tắc nào. Tài liệu không có code viết sẵn. Mỗi người tự viết phần SQL của mình, vì đề chấm điểm từng người và giảng viên sẽ hỏi cả phần của người khác.

* **Tìm phần của mình:** xem bảng phân công ngay dưới, rồi tìm mục có mã của mình ở cuối tiêu đề (ví dụ "– 2A").  
* **Mã người:** chữ số là phần của đề (1, 2, 3), chữ cái là thứ tự người trong phần đó. 1A làm Phần 1; 2A, 2B, 2C làm Phần 2; 3A, 3B làm Phần 3\.  
* **Tên bảng và tên cột** lấy đúng theo mục 3.2 của báo cáo BTL1. Riêng LỊCH SỬ TRẠNG THÁI đã đổi, xem mục riêng bên dưới.  
* **Hệ quản trị CSDL là MS SQL Server.** Mọi câu lệnh viết theo T-SQL.

## **Ai làm gì (đội hình 1-3-2)**

1A: Phúc Võ

Đề có một luật cứng: ai không tự viết ít nhất một trigger, hàm hoặc stored procedure (SP) ở Phần 2 thì bị 0 điểm BTL2. Vì vậy ba người ngoài đội Phần 2 (1A, 3A, 3B) vẫn mỗi người viết một đối tượng Phần 2, chọn cái gắn sát nhất với việc chính của họ. Đội Phần 2 vẫn chịu trách nhiệm chung cho cả Phần 2\.

| Người | Việc chính | Đối tượng Phần 2 tự viết | Việc thêm |
| :---- | :---- | :---- | :---- |
| 1A | 1.1 tạo 22 bảng, 1.2 dữ liệu mẫu | Trigger tự tính tiền đơn hàng (2.2.2) | Contract lược đồ, file chạy toàn bộ DB, ghép báo cáo cuối, kịch bản demo |
| 2A | 2.1 | 3 SP thêm, sửa, xóa phiên bản sản phẩm | – |
| 2B | 2.2.1 và 2.3 (SP thống kê) | Trigger kiểm tra topping mua kèm, SP thống kê bán chạy | – |
| 2C | 2.4 (Hàm 1), phụ trách chung Phần 2 | Hàm xếp hạng khách hàng | Contract SQL, review cả 10 đối tượng Phần 2, giữ file chạy toàn bộ test SQL |
| 3A | Toàn bộ backend | SP danh sách phiên bản (SP1 của 2.3) | Contract API, ghép và kiểm thử toàn hệ thống |
| 3B | Toàn bộ frontend | Hàm số tiền còn phải hoàn (Hàm 2 của 2.4) | Ghi lại các bước demo, danh sách ảnh cần chụp, video dự phòng |

Phần 3 chia theo tầng chứ không chia theo màn hình: 3A giữ toàn bộ backend, 3B giữ toàn bộ frontend. Nhờ vậy hai người không bao giờ sửa chung một file.

## **6 điều cả nhóm chốt ngày 23/11**

Đây là nội dung buổi chốt contract ngày 23/11. Sau ngày này không ai tự ý đổi các lựa chọn dưới đây.

| Điều cần chốt | Chọn | Vì sao |
| :---- | :---- | :---- |
| Hệ quản trị CSDL | MS SQL Server | Slide môn học dạy SP, hàm, trigger, cursor trên SQL Server \[4B\_AdvancedSQL.pdf, slide 1\]. |
| Bảng làm mục 2.1 | PHIEN\_BAN\_SAN\_PHAM | Chỉ là một bảng, có nhiều thứ để kiểm tra (giá, dung tích, khối lượng), và lý do cấm xóa rất rõ. Nếu chọn SAN\_PHAM thì thêm một sản phẩm phải ghi vào 3 bảng, trái với yêu cầu "MỘT bảng" của đề. |
| Ràng buộc cho 2.2.1 | SC21: topping mua kèm | Phải đọc nhiều dòng và nhiều bảng nên CHECK không làm được. |
| Thuộc tính suy diễn cho 2.2.2 | Thành tiền → Tổng tiền hàng → Tổng tiền phải trả | Là chuỗi ba bước, đúng kiểu "phải tính B trước rồi mới tính A" mà đề nhắc. |
| Hai hàm 2.4 | Hàm 1: hạng khách hàng. Hàm 2: số tiền còn phải hoàn | Một hàm về bán hàng, một hàm về thanh toán, nên không bị trừ điểm vì trùng nội dung. |
| Ứng dụng | Web, backend và frontend tách riêng | 3A và 3B tự chọn công nghệ, nhưng phải chốt trong ngày 23/11. |

**Lưu ý về 3 cột mới.** BTL1 không lưu thành tiền và hai cột tổng tiền; báo cáo cũ ghi rằng chúng được tính bằng truy vấn (mục 3.1.1). BTL2 thêm 3 cột này để trigger tự tính. Trong báo cáo phải giải thích đây là dư thừa có kiểm soát, giống cột TrangThaiHienTai ở mục 3.5 BTL1.

## **LỊCH SỬ TRẠNG THÁI sau khi đổi thành thực thể yếu**

Nhóm đã đổi LỊCH SỬ TRẠNG THÁI thành thực thể yếu, với Mã lịch sử là khóa bộ phận. Khi chuyển sang bảng, khóa chính gồm khóa chính của chủ sở hữu ghép với khóa bộ phận \[3A\_RelationalDataModelAndRelationalMapping.pdf, slide 45\]:

* Trước: khóa chính là MaLichSu, còn MaDonHang chỉ là khóa ngoại.  
* Sau: khóa chính là (MaDonHang, MaLichSu). MaDonHang vừa thuộc khóa chính vừa là khóa ngoại trỏ tới DON\_HANG.  
* MaNguoiDung giữ nguyên: khóa ngoại cho phép NULL, vì có bản ghi do hệ thống tự tạo.  
* Số bảng không đổi: vẫn 22 bảng, vẫn 19 bảng được tính. Chỉ chuyển một bảng từ nhóm "thực thể mạnh" sang nhóm "thực thể yếu" trong bảng đếm ở mục 3.4.

**Ba chỗ phải sửa theo:**

1. **GHI NHẬN là quan hệ định danh, không phải quan hệ đệ quy.** Trên file EERD, nó là hình thoi đôi nối ĐƠN HÀNG với LỊCH SỬ TRẠNG THÁI. Quan hệ đệ quy thì nối một thực thể với chính nó, như PHÂN CẤP của DANH MỤC. Khi viết báo cáo và vấn đáp, gọi đúng là "quan hệ định danh".  
2. **Sửa một câu ở mục 1.3.4 Part 1\.** Câu "mỗi bản ghi có mã lịch sử duy nhất" phải đổi thành "mã lịch sử chỉ duy nhất trong từng đơn". Nếu mã duy nhất trong toàn hệ thống thì nó đã là khóa riêng, mà thực thể yếu thì không có khóa riêng \[2A\_EntityRelationship Model.pdf, slide 47\].  
3. **Bỏ thuộc tính "Số thứ tự trong đơn".** Mã lịch sử giờ đã đánh số trong từng đơn, nên hai thuộc tính này làm cùng một việc. Chuyển quy tắc "tăng liên tiếp từ 1" của SC13 sang Mã lịch sử.

Không đối tượng nào ở Phần 2 phải đọc bảng này, vì trạng thái hiện tại của đơn đã có sẵn trong cột DON\_HANG.TrangThaiHienTai. Thay đổi này chỉ ảnh hưởng 1A: câu CREATE TABLE và dữ liệu mẫu (mỗi đơn đánh MaLichSu từ 1, bản ghi cuối phải khớp trạng thái hiện tại).

## **Repo: file nào của ai**

Mỗi đối tượng SQL nằm trong một file riêng, và mỗi file chỉ có một người được sửa. Đây là cách đơn giản nhất để không bao giờ bị conflict.

| Đường dẫn | Chủ |
| :---- | :---- |
| database/run\_all.sql | 1A |
| database/schema/create\_tables.sql | 1A |
| database/triggers/derived/trg\_ctdh\_tinhtien.sql | 1A |
| database/triggers/derived/trg\_dh\_tinhphaitra.sql | 1A |
| database/triggers/business/trg\_ctdh\_muakem.sql | 2B |
| database/seed/seed\_data.sql | 1A |
| database/functions/fn1/fn\_xephangkhachhang.sql | 2C |
| database/functions/fn2/fn\_sotienconphaihoan.sql | 3B |
| database/procedures/crud/ (sp\_themphienban.sql, sp\_suaphienban.sql, sp\_xoaphienban.sql) | 2A |
| database/procedures/read/list/sp\_danhsachphienban.sql | 3A |
| database/procedures/read/aggregate/sp\_thongkebanchay.sql | 2B |
| database/tests/\<tên đối tượng\>.test.sql | Chủ của đối tượng đó |
| database/tests/run\_all\_tests.sql | 2C |
| backend/ | 3A |
| frontend/ | 3B |
| docs/btl2/contracts/schema-contract.md | 1A |
| docs/btl2/contracts/sql-contract.md | 2C |
| docs/btl2/contracts/api-contract.md | 3A |
| docs/btl2/contributions/\<mã người\>.md | Mỗi người một file |
| docs/btl2/report-final/ và docs/btl2/demo/ | 1A |
| .gitattributes, .gitignore, README.md | 1A |

**Thứ tự chạy trong run\_all.sql:**

1. Tạo bảng.  
2. Tạo trigger 2.2.2, rồi trigger 2.2.1.  
3. Nạp dữ liệu mẫu. Bước này phải chạy sau trigger, để trigger tự tính cột tiền và kiểm tra SC21 ngay trên dữ liệu mẫu.  
4. Tạo hai hàm, rồi tạo các SP.  
5. Chạy test.

File run\_all.sql dùng chế độ SQLCMD, mỗi file con là một dòng :r. Chạy bằng lệnh sqlcmd \-i, hoặc mở trong SSMS và bật SQLCMD Mode.

## **Quy tắc làm việc để không conflict khi merge**

### **Git**

1. Mỗi người làm trên một branch riêng tên feat/btl2-\<mã\>, ví dụ feat/btl2-2b. Không push thẳng lên main, không force-push.  
2. Chỉ commit file của mình. PR nào đụng file của người khác thì không được merge. 2C duyệt PR về SQL, 3A duyệt PR về app.  
3. Mỗi PR ghi rõ: đổi file nào, chạy thế nào, một ca chạy đúng và một ca báo lỗi.  
4. Mỗi sáng, trước khi code, chạy git fetch rồi git rebase origin/main. PR nên nhỏ và merge trong ngày, đừng dồn một PR lớn vào 27/11.  
5. Thứ tự merge: 1A (contract, bảng, dữ liệu, run\_all) → các file SQL của Phần 2 (thứ tự nào cũng được) → backend của 3A → frontend của 3B → 3A ghép toàn hệ thống.

### **SQL**

1. File nào chứa SP, hàm hay trigger cũng mở đầu bằng CREATE OR ALTER, nên chạy lại bao nhiêu lần cũng không lỗi. Lệnh này cần SQL Server 2016 SP1 trở lên; 1A ghi phiên bản vào schema-contract.  
2. Ngày 23/11, 1A ghi sẵn mọi đường dẫn vào run\_all.sql, và mỗi người commit một file trống đúng tên của mình. Từ đó không ai phải sửa run\_all.sql nữa.  
3. Ngoài 1A, không ai sửa file tạo bảng hay file dữ liệu mẫu. Cần thêm cột hoặc thêm dòng thì mở issue gửi 1A. Dữ liệu riêng để test thì để trong file test của mình, bọc trong BEGIN TRAN … ROLLBACK.  
4. Mỗi người dùng một dải mã lỗi riêng khi báo lỗi bằng THROW: 1A 51xxx, 2A 52xxx, 2B 53xxx, 2C 54xxx, 3A 55xxx. Backend nhận biết lỗi theo số, nên sửa câu thông báo không làm hỏng backend. Slide dạy RAISERROR \[4B\_AdvancedSQL.pdf, slide 48\], nhưng RAISERROR với câu tự viết luôn trả mã 50000, còn THROW cho đặt mã riêng.  
5. Hàm không được báo lỗi bằng THROW. Hàm báo lỗi bằng một giá trị trả về đặc biệt, và các giá trị này ghi trong sql-contract.  
6. Tên tham số, kiểu dữ liệu và tên cột kết quả của mọi SP, hàm đều ghi trong sql-contract và không đổi sau 23/11, vì 3A và 3B code dựa vào đó.  
7. Lưu file .sql dạng UTF-8 (trong SSMS: File \> Save As \> Save with Encoding). Chuỗi tiếng Việt viết N'...', cột chữ dùng NVARCHAR. 1A thêm file .gitattributes có dòng \* text=auto ngay ngày đầu, để việc Windows và macOS xuống dòng khác nhau không biến cả file thành thay đổi.

### **App và tài liệu**

1. Chỉ 3A sửa package, file chạy chính và cấu hình của backend; chỉ 3B sửa các file tương ứng của frontend. Không commit file .env, chỉ commit .env.example.  
2. Contract nào thì chỉ chủ contract đó được sửa: tăng số phiên bản, ghi lại thay đổi, báo cả nhóm. Không đổi tên cột hay kiểu dữ liệu qua tin nhắn.  
3. Mỗi người chỉ viết vào file docs/btl2/contributions/\<mã\>.md của mình. 1A ghép các file này thành báo cáo cuối.

## **Phần 1 – 1A: tạo bảng và dữ liệu mẫu**

### **1.1 Tạo 22 bảng**

Tạo bảng theo thứ tự dưới đây, để bảng được trỏ tới luôn có trước bảng trỏ tới nó:

1. NGUOI\_DUNG → TAI\_KHOAN, KHACH\_HANG, QUAN\_TRI\_VIEN → DIA\_CHI\_NHAN\_HANG  
2. DANH\_MUC → SAN\_PHAM → DO\_UONG\_PHA\_CHE, TOPPING, HINH\_ANH\_SAN\_PHAM, PHIEN\_BAN\_SAN\_PHAM  
3. MA\_GIAM\_GIA → AP\_DUNG\_MA\_GIAM\_GIA; DON\_VI\_GIAO\_HANG → SDT\_DON\_VI\_GIAO\_HANG  
4. GIO\_HANG → CHI\_TIET\_GIO\_HANG → DON\_HANG → CHI\_TIET\_DON\_HANG → DANH\_GIA, LICH\_SU\_TRANG\_THAI, GIAO\_DICH\_THANH\_TOAN

**Ràng buộc nào làm được trong CREATE TABLE thì phải đặt ở đó.** Đề cấm dùng trigger cho những ràng buộc này:

* Khóa ngoại ghép giữ đúng như mục 3.2 BTL1: (MaGioHang, STTDongMuaKem) trỏ tới CHI\_TIET\_GIO\_HANG; (MaDonHang, STTDongMuaKem) trỏ tới CHI\_TIET\_DON\_HANG; (MaDonHang, STTDong) của DANH\_GIA trỏ tới CHI\_TIET\_DON\_HANG.  
* UNIQUE (theo mục 3.6.1 BTL1): TAI\_KHOAN.MaNguoiDung, TenDangNhap, MaNhanSu, ChuoiMaSuDung, DON\_HANG.MaGioHang, và cặp (MaDonHang, STTDong) của DANH\_GIA.  
* CHECK trên một dòng: giá, đơn giá lúc đặt và số lượng lớn hơn 0; phí giao và tiền giảm không âm (SC07); số sao từ 1 đến 5; thời điểm bắt đầu trước thời điểm kết thúc (SC08); một dòng không tự mua kèm chính nó; danh mục không tự làm cha của chính nó (SC05).  
* CHECK cho giao dịch (SC16): giao dịch thu thì không có giao dịch gốc; giao dịch hoàn thì phải có giao dịch gốc và quản trị viên khởi tạo.  
* Sau khi thêm cột suy diễn: CHECK SoTienGiamGia \<= TongTienHang (SC07). Vì vậy khi tạo đơn phải ghi đơn với tiền giảm bằng 0, thêm các dòng hàng, rồi mới cập nhật tiền giảm.  
* Bẫy của SQL Server: khóa ngoại trỏ về chính bảng của nó (MaDanhMucCha, MaGiaoDichGoc, STTDongMuaKem) không dùng được ON DELETE CASCADE hay SET NULL, vì SQL Server báo lỗi "multiple cascade paths". Để NO ACTION. Cách này cũng hợp với SC20: dữ liệu đã liên quan giao dịch không được xóa hẳn.

### **1.2 Dữ liệu mẫu**

Đề yêu cầu mỗi bảng có ít nhất 5 dòng có nghĩa. Dữ liệu phải có sẵn các trường hợp mà phần demo cần, nếu không thì demo không có gì để chạy:

| Bảng | Số dòng | Phải có sẵn | Dùng cho |
| :---- | :---- | :---- | :---- |
| NGUOI\_DUNG và hai lớp con | 12 | 8 khách, 3 quản trị viên, 1 người vừa là khách vừa là quản trị viên | Chứng minh thiết kế BTL1 |
| DANH\_MUC | 6 | Hai cấp, ví dụ Cà phê → Cà phê pha phin | Lọc danh mục con trong SP danh sách |
| SAN\_PHAM | 12 | 8 đồ uống, 4 topping, 1 sản phẩm đã ngừng kinh doanh | SC21, SP thống kê, 2.1 |
| PHIEN\_BAN\_SAN\_PHAM | 20 | Đồ uống có dung tích, topping không có dung tích (SC04). Có đủ: 1 phiên bản đã bán, 1 phiên bản chỉ nằm trong giỏ, 1 phiên bản chưa ai chọn, 1 sản phẩm chỉ có 1 phiên bản | Các trường hợp xóa của 2.1 |
| GIO\_HANG và CHI\_TIET\_GIO\_HANG | 15 và khoảng 30 | Mỗi đơn cần một giỏ riêng (MaGioHang trong DON\_HANG là UNIQUE), thêm 2 giỏ đang hoạt động và 1 giỏ đã bỏ | 2.1 |
| DON\_HANG | 12 | Từ 2025 đến 2026, đủ 6 trạng thái, cả COD lẫn trực tuyến, 2 đơn dùng mã giảm giá | SP thống kê, Hàm 1, Hàm 2 |
| CHI\_TIET\_DON\_HANG | khoảng 30 | Topping mua kèm (số phần chia hết cho số ly) và topping mua riêng | SC21, 2.2.2 |
| LICH\_SU\_TRANG\_THAI | khoảng 40 | Mỗi đơn đánh MaLichSu từ 1; bản ghi cuối khớp TrangThaiHienTai (SC13) | Dữ liệu nhất quán khi vấn đáp |
| GIAO\_DICH\_THANH\_TOAN | khoảng 15 | Đơn trực tuyến đã hủy và đã hoàn; đơn trực tuyến đã hủy chưa hoàn; một lần hoàn đang chờ; đơn COD giao thất bại; một lần thu thất bại rồi thu lại | Hàm 2 |
| Khách hàng (qua đơn hàng) | – | Mỗi hạng Vàng, Bạc, Đồng có một khách; một khách mua 3 tháng liên tiếp; một khách chưa có đơn | Hàm 1 |

Khi thêm dòng chi tiết đơn, để trống ba cột tiền cho trigger tự tính. Tự gõ số thì rất dễ lệch công thức và bị lộ khi demo.

## **2.2.2 – 1A: trigger tự tính tiền đơn hàng**

**Mục đích:** mỗi khi dòng hàng của đơn thay đổi, ba cột tiền của đơn tự cập nhật đúng, không ai phải tính tay. Công thức lấy từ mục 2.3 BTL1:

| Bước | Cột mới | Cách tính | Cần gì trước |
| :---- | :---- | :---- | :---- |
| 1 | CHI\_TIET\_DON\_HANG.ThanhTien | SoLuong × DonGiaLucDat | Không cần gì |
| 2 | DON\_HANG.TongTienHang | Cộng ThanhTien của mọi dòng trong đơn | Bước 1 phải xong |
| 3 | DON\_HANG.TongTienPhaiTra | TongTienHang \+ PhiGiaoHang − SoTienGiamGia | Bước 2 phải xong |

**Khi nào phải tính lại:**

* Thêm dòng hàng, sửa số lượng hoặc đơn giá, xóa dòng hàng: tính lại cả 3 bước.  
* Chuyển một dòng sang đơn khác: tính lại bước 2 và 3 cho cả đơn cũ lẫn đơn mới.  
* Đổi phí giao hoặc tiền giảm của đơn: chỉ tính lại bước 3\.  
* Đổi giá bán hiện tại của phiên bản: không tính lại gì, vì đơn đã chốt giá lúc đặt (SC06). Giảng viên rất hay hỏi câu này.

**Cách viết:**

* trg\_CTDH\_TinhTien chạy sau INSERT, UPDATE, DELETE trên CHI\_TIET\_DON\_HANG. Nó gom mã đơn từ cả hai bảng ảo inserted và deleted, rồi tính lại lần lượt bước 1, 2, 3 cho các đơn đó.  
* Viết sao cho đúng cả khi một câu lệnh đụng nhiều dòng. Trigger SQL Server chạy một lần cho cả câu lệnh, nên kiểu SELECT @x \= … FROM INSERTED trong ví dụ của slide \[4A\_SQL.pdf, slide 104\] sẽ sai khi một câu INSERT thêm nhiều dòng.  
* trg\_DH\_TinhPhaiTra chạy sau UPDATE trên DON\_HANG, nhưng chỉ làm việc khi phí giao hoặc tiền giảm thay đổi. Điều kiện này tránh vòng lặp, vì trigger thứ nhất cũng cập nhật DON\_HANG.

**Demo:** dùng lại ví dụ ở mục 3.7 BTL1. Hai ly 35.000 đ và hai phần topping 5.000 đ cho tổng tiền hàng 80.000 đ; giảm 8.000 đ và phí giao 15.000 đ cho tổng phải trả 87.000 đ. Sau đó sửa số lượng, xóa một dòng, thử đặt tiền giảm lớn hơn tổng tiền hàng để thấy CHECK chặn, và đổi giá bán để thấy đơn cũ không đổi.

## **2.1 – 2A: thêm, sửa, xóa phiên bản sản phẩm**

**Mục đích:** ba SP là cửa duy nhất để app ghi vào bảng PHIEN\_BAN\_SAN\_PHAM. Mỗi SP kiểm tra từng lỗi theo thứ tự và báo đúng một câu cụ thể, mã lỗi trong dải 52xxx. Phần ghi dữ liệu đặt trong TRY…CATCH có transaction, giống mẫu ở \[4B\_AdvancedSQL.pdf, slide 44\].

* sp\_ThemPhienBan(@MaPhienBan, @MaSanPham, @TenPhienBan, @GiaBanHienTai, @TrangThaiKhaDung, @DungTichMl, @KhoiLuongG)  
* sp\_SuaPhienBan: cùng bộ tham số với sp\_ThemPhienBan  
* sp\_XoaPhienBan(@MaPhienBan)

**Kiểm tra khi thêm và sửa.** Kể cả điều đã có CHECK, SP vẫn kiểm lại để báo một câu tiếng Việt dễ hiểu thay cho lỗi hệ thống. SC04 (dòng 6 và 7\) cần biết sản phẩm là đồ uống hay topping, nên chỉ kiểm được trong SP, không đặt CHECK được.

| \# | Lỗi | Câu báo lỗi mẫu |
| :---- | :---- | :---- |
| 1 | Mã phiên bản trống. Khi thêm: mã đã có. Khi sửa: mã không có | Phiên bản 'PB021' đã tồn tại. |
| 2 | Mã sản phẩm không tồn tại | Sản phẩm 'SP099' không tồn tại. |
| 3 | Sản phẩm đã ngừng kinh doanh (chỉ khi thêm) | 'Trà đào' đã ngừng kinh doanh, không thể thêm phiên bản mới. |
| 4 | Tên trống, quá dài, hoặc trùng tên trong cùng sản phẩm (khi sửa thì không so với chính nó) | 'Cà phê sữa' đã có phiên bản 'Size M'. |
| 5 | Giá trống hoặc không lớn hơn 0 (SC07) | Giá bán phải lớn hơn 0 đ. |
| 6 | Sản phẩm là đồ uống nhưng dung tích không dương, hoặc có khối lượng (SC04) | Phiên bản đồ uống phải có dung tích lớn hơn 0 ml và để trống khối lượng. |
| 7 | Sản phẩm là topping nhưng có dung tích, hoặc khối lượng không dương (SC04) | Phiên bản topping không có dung tích; khối lượng nếu nhập phải lớn hơn 0 g. |
| 8 | Trạng thái không nằm trong danh sách đã chốt | Trạng thái 'abc' không hợp lệ. |
| 9 | Khi sửa: đổi sản phẩm của một phiên bản đã nằm trong đơn hoặc giỏ | Không thể chuyển PB012 sang sản phẩm khác vì đã có 14 dòng đơn hàng. |

Đổi giá luôn được phép, vì đơn cũ dùng giá đã chốt lúc đặt (SC06).

**Khi nào được xóa, khi nào không.** Đề bắt giải thích phần này trong báo cáo:

| Trường hợp | Kết quả | Vì sao |
| :---- | :---- | :---- |
| Phiên bản không tồn tại | Chặn | Tránh báo "xóa thành công" khi thật ra không xóa gì |
| Đã nằm trong một đơn hàng | Chặn, gợi ý chuyển sang không khả dụng bằng sp\_SuaPhienBan | SC20: dữ liệu đã liên quan giao dịch không được xóa hẳn, để giữ doanh thu, đánh giá và căn cứ hoàn tiền |
| Đang nằm trong một giỏ hàng | Chặn, báo số giỏ đang hoạt động có chứa nó | Khách đang chọn món này; giỏ cũ là lịch sử. Khóa ngoại cũng sẽ chặn, nhưng SP nói rõ lý do |
| Là phiên bản cuối cùng của sản phẩm | Chặn | Mục 1.3.2 BTL1: mỗi sản phẩm có ít nhất một phiên bản |
| Các trường hợp còn lại (ví dụ tạo nhầm, chưa ai chọn) | Cho xóa | Không mất dữ liệu nghiệp vụ nào |

**Phía app:** 3A viết API gọi đúng ba SP này, không có câu INSERT, UPDATE, DELETE nào viết thẳng trong backend. 3B làm form 3.1 dùng chung cho thêm và sửa: chọn đồ uống thì hiện ô dung tích, chọn topping thì hiện ô khối lượng, để người dùng thấy ngay quy tắc SC04.

## **2.2.1 – 2B: trigger kiểm tra topping mua kèm (SC21)**

**Mục đích:** chặn các dòng mua kèm sai. Một dòng chi tiết đơn đang mua kèm một dòng khác (có STTDongMuaKem) phải đúng cả ba điều:

1. Dòng đó là topping.  
2. Dòng được mua kèm (cùng đơn) là đồ uống pha chế.  
3. Số phần topping chia hết cho số ly của dòng đồ uống. Ví dụ trong SC21: hai ly, mỗi ly một phần trân châu, thì dòng trân châu có số lượng 2\.

Khóa ngoại ghép đã bảo đảm hai dòng thuộc cùng một đơn, nhưng không biết dòng nào là topping, dòng nào là đồ uống (mục 3.7 BTL1 cũng nói vậy). Phải đọc qua 4 bảng mới biết, nên CHECK không làm được.

**Những thao tác có thể làm sai, và cách xử lý:**

* Thêm dòng chi tiết đơn, hoặc sửa phiên bản, dòng được mua kèm hay số lượng của dòng topping: trigger trg\_CTDH\_MuaKem chặn.  
* Sửa số ly của dòng đồ uống (ví dụ 2 ly thành 3 ly nhưng topping vẫn 2 phần): cũng trigger này chặn. Vì vậy trigger phải xét mỗi dòng ở cả hai vai, vai dòng topping và vai dòng đồ uống.  
* Chuyển một phiên bản đã bán sang sản phẩm khác: SP sửa của 2A đã chặn, chỉ cần nêu trong báo cáo.  
* Đổi một sản phẩm từ đồ uống sang topping: phân tích trong báo cáo; viết thêm trigger nếu còn thời gian.

Câu báo lỗi chỉ rõ dòng sai, mã lỗi trong dải 53xxx, ví dụ: "Đơn DH0007, dòng 3: 3 phần topping không chia hết cho 2 ly của dòng 2." Giỏ hàng có cùng quy tắc nhưng chỉ nêu trong báo cáo, vì viết thêm một trigger giống hệt cho giỏ sẽ bị trừ điểm do lặp nội dung.

**Demo:** gắn topping vào đồ uống (thành công); gắn topping vào topping (lỗi); 3 phần cho 2 ly (lỗi); đổi số ly của dòng đồ uống (lỗi); một câu INSERT 3 dòng có 1 dòng sai (cả câu bị hủy).

## **2.3 SP2 – 2B: thống kê sản phẩm bán chạy**

**Mục đích:** trả lời câu hỏi "trong khoảng thời gian này, sản phẩm nào bán được nhiều".

* Tham số: sp\_ThongKeBanChay(@TuNgay, @DenNgay, @MaDanhMuc, @SoLuongToiThieu).  
* Nối 5 bảng: DON\_HANG, CHI\_TIET\_DON\_HANG, PHIEN\_BAN\_SAN\_PHAM, SAN\_PHAM, DANH\_MUC.  
* WHERE: đơn đặt trong khoảng ngày, đơn đã Hoàn tất, và đúng danh mục nếu có chọn. Trạng thái lấy thẳng từ cột TrangThaiHienTai, không cần đọc lịch sử.  
* GROUP BY theo sản phẩm, tính tổng số lượng, số đơn, tổng doanh thu (SUM của ThanhTien) và đơn giá trung bình.  
* HAVING chỉ giữ sản phẩm có tổng số lượng từ @SoLuongToiThieu trở lên. ORDER BY doanh thu giảm dần.  
* Báo lỗi (dải 53xxx) khi ngày bắt đầu sau ngày kết thúc, hoặc ngưỡng là số âm.

SP này dùng cột ThanhTien do trigger của 1A tính sẵn. Nếu giảng viên hỏi "sao phải lưu cột suy diễn", đây là câu trả lời: khi thống kê không phải tính lại từng dòng.

## **2.4 Hàm 1 – 2C: xếp hạng khách hàng theo năm**

**Mục đích:** cho biết một khách đạt hạng gì trong một năm. Tên hàm là fn\_XepHangKhachHang(@MaKhachHang, @Nam), trả về một chuỗi chữ.

1. **Kiểm tra tham số.** Khách không tồn tại, hoặc năm nhỏ hơn năm khách bắt đầu dùng dịch vụ, hoặc năm lớn hơn năm hiện tại: trả về chuỗi bắt đầu bằng "LỖI:". Hàm trong SQL Server không được dùng THROW hay RAISERROR, nên phải báo lỗi bằng giá trị trả về.  
2. **Dùng cursor** duyệt các đơn đã Hoàn tất của khách trong năm, theo thứ tự ngày đặt.  
3. **Trong vòng lặp:** cộng tổng tiền phải trả và đếm số đơn; đồng thời đếm chuỗi tháng mua liên tiếp dài nhất, bằng cách so tháng của đơn này với đơn trước. Đơn hoàn tất không bao giờ bị hoàn tiền (SC16), nên không phải trừ gì.  
4. **Kết luận bằng IF:** từ 3.000.000 đ và 10 đơn trở lên là Vàng; từ 1.000.000 đ là Bạc; trên 0 đ là Đồng; không có đơn thì trả "Chưa có đơn". Mua từ 3 tháng liên tiếp trở lên thì được nâng một hạng.

Các ngưỡng trên chỉ là gợi ý, nhóm tự chỉnh. Chuỗi tháng liên tiếp là lý do thật sự phải dùng cursor: nếu chỉ cộng tiền thì một câu SUM là đủ, và giảng viên sẽ hỏi vì sao phải dùng cursor. Hàm dùng cột TongTienPhaiTra của 1A, nên 2C chạy thử sau khi trigger 2.2.2 đã vào main.

## **2.3 SP1 – 3A: danh sách phiên bản, và màn hình 3.2 – 3B**

**Mục đích:** cấp dữ liệu cho màn hình chính của app. Mỗi ô lọc trên màn hình ứng với một tham số trong WHERE của SP, đúng yêu cầu "danh sách lấy bằng cách gọi SP với tham số người dùng nhập" của đề.

* Tham số: sp\_DanhSachPhienBan(@TuKhoa, @MaDanhMuc, @GiaTu, @GiaDen, @TrangThaiKhaDung, @SapXepTheo, @Chieu).  
* Nối PHIEN\_BAN\_SAN\_PHAM, SAN\_PHAM, DANH\_MUC, và nối ngoài (LEFT JOIN) DO\_UONG\_PHA\_CHE, TOPPING để biết loại sản phẩm. SP dùng đúng bảng của 2.1, như đề yêu cầu.  
* Tham số nào để NULL thì bỏ qua bộ lọc đó. Từ khóa được tìm trong cả tên sản phẩm lẫn tên phiên bản.  
* Lọc theo danh mục thì lấy luôn các danh mục con, bằng CTE đệ quy trên MaDanhMucCha. Điểm này giúp SP đủ độ phức tạp.  
* Sắp xếp bằng CASE theo @SapXepTheo (tên, giá, danh mục) và @Chieu (tăng hoặc giảm). Không ghép chuỗi SQL động, nên không bị SQL injection.  
* Báo lỗi (dải 55xxx) khi giá từ lớn hơn giá đến.  
* Kết quả có thêm cột CoTheXoa, bằng 0 khi phiên bản đã nằm trong đơn hoặc giỏ. Frontend dùng cột này để làm mờ nút Xóa. Đây chỉ là gợi ý cho giao diện; SP xóa của 2A vẫn kiểm tra lại.

**Màn hình 3.2 (3B làm giao diện, 3A làm API):**

* Thanh lọc gồm ô từ khóa, ô chọn danh mục, hai ô giá, ô chọn trạng thái và nút Tìm.  
* Bấm tiêu đề cột để sắp xếp: app gọi lại SP với cách sắp xếp mới, không tự sắp xếp trên trình duyệt.  
* Nút Thêm và Sửa mở form 3.1. Nút Xóa hỏi lại cho chắc rồi gọi SP xóa; nếu bị chặn thì hiện nguyên văn câu báo lỗi.  
* Không có kết quả thì hiện câu "Không có phiên bản nào khớp bộ lọc".

Bản phác màn hình 3.2 (dữ liệu chỉ để minh họa):

![màn hình 3.2 · bản phác, dữ liệu minh họa][image1]

Câu báo lỗi màu đỏ trong bản phác lấy nguyên văn từ SP xóa. Nút Xóa của PB015 không bị làm mờ vì phiên bản này chưa bán, nhưng SP vẫn chặn vì đó là phiên bản cuối cùng của sản phẩm. Nghĩa là giao diện chỉ gợi ý, còn SP mới là nơi kiểm tra thật.

## **2.4 Hàm 2 – 3B: số tiền còn phải hoàn của một đơn**

**Mục đích:** trước khi quản trị viên tạo giao dịch hoàn tiền, hàm cho biết đơn còn phải hoàn bao nhiêu. Hàm làm theo SC15 và SC16: chỉ đơn đã hủy và đã trả tiền trực tuyến mới được hoàn, và hoàn đủ số đã thu. Đơn COD giao thất bại thì cửa hàng giữ khoản tài xế đã ứng. Tên hàm là fn\_SoTienConPhaiHoan(@MaDonHang), trả về một số tiền.

1. **Kiểm tra, trả mã âm:** −1 khi mã đơn trống hoặc không tồn tại; −2 khi đơn chưa ở trạng thái Đã hủy; −3 khi còn giao dịch đang chờ kết quả. Bảng giải thích các mã này ghi trong sql-contract và trong báo cáo.  
2. **Dùng cursor** duyệt các giao dịch của đơn theo thời gian.  
3. **Trong vòng lặp, dùng IF:** giao dịch thất bại thì bỏ qua; đang chờ thì đánh dấu để trả −3; thu trực tuyến thành công thì ghi nhận số đã thu; thu COD thì không tính; hoàn thành công thì cộng vào số đã hoàn.  
4. **Kết quả:** số đã thu trực tuyến trừ số đã hoàn. Theo SC16, kết quả chỉ có thể là 0 hoặc đúng bằng số đã thu.

Hàm 2 không trùng Hàm 1: Hàm 1 xét nhiều đơn của một khách, còn Hàm 2 xét nhiều giao dịch của một đơn.

## **Màn hình 3.3 và phần tích hợp**

**Màn hình 3.3 (3B làm giao diện, 3A làm API)** là một trang Báo cáo gồm ba khung:

* Bán chạy: chọn khoảng ngày, danh mục và số lượng tối thiểu, bấm Thống kê để gọi SP2.  
* Hạng khách hàng: chọn khách và năm để gọi Hàm 1; kết quả bắt đầu bằng "LỖI:" thì hiện màu đỏ.  
* Hoàn tiền: nhập mã đơn để gọi Hàm 2; mã âm được dịch thành câu dễ hiểu.

Đề chỉ cần 3.3 minh họa ít nhất một SP hoặc hàm. Làm đủ ba khung để 2B, 2C và 3B đều demo được phần của mình trên app.

**Tích hợp, kiểm thử, báo cáo:**

* 3A chạy run\_all.sql trên DB trống, ghép backend với frontend và kiểm thử từ giao diện tới DB thật. Lỗi ở file nào thì trả về chủ file đó sửa.  
* 2C chạy toàn bộ test SQL mỗi khi có PR SQL mới.  
* 3B ghi lại các bước thao tác demo và danh sách ảnh cần chụp, quay video dự phòng.  
* 1A ghép 6 file đóng góp thành báo cáo cuối và kịch bản demo.

## **Kiểm tra không trùng nội dung**

Đề trừ điểm khi hai đối tượng làm việc giống nhau. Bảng dưới cho thấy 10 đối tượng Phần 2 đều làm việc khác nhau, và cả 6 người đều có tên:

| Đối tượng | Mục | Người viết | Làm gì |
| :---- | :---- | :---- | :---- |
| sp\_ThemPhienBan, sp\_SuaPhienBan, sp\_XoaPhienBan | 2.1 | 2A | Ghi một phiên bản sản phẩm, có kiểm tra (SC04, SC07, SC20) |
| trg\_CTDH\_MuaKem | 2.2.1 | 2B | Kiểm tra dòng topping mua kèm (SC21) |
| trg\_CTDH\_TinhTien, trg\_DH\_TinhPhaiTra | 2.2.2 | 1A | Tính 3 cột tiền của một đơn |
| sp\_DanhSachPhienBan | 2.3 | 3A | Danh sách phiên bản theo bộ lọc, không tổng hợp |
| sp\_ThongKeBanChay | 2.3 | 2B | Số lượng và doanh thu theo sản phẩm |
| fn\_XepHangKhachHang | 2.4 | 2C | Hạng của một khách trong một năm |
| fn\_SoTienConPhaiHoan | 2.4 | 3B | Số tiền một đơn còn phải hoàn |

## **Checklist trước khi nộp**

Chỉ tick khi đã chạy thật trên DB dựng lại từ đầu bằng run\_all.sql.

- [ ] 1.1: đủ 22 bảng; không có trigger nào làm việc mà CHECK làm được.  
- [ ] 1.2: bảng nào cũng có ít nhất 5 dòng có nghĩa, có đủ các trường hợp trong bảng dữ liệu mẫu.  
- [ ] 2.1: mỗi câu báo lỗi chỉ đúng một lỗi; báo cáo có bảng khi nào được xóa.  
- [ ] 2.2.1: báo cáo liệt kê các thao tác có thể làm sai; trigger đúng cả khi INSERT nhiều dòng.  
- [ ] 2.2.2: ba cột tiền đúng sau khi thêm, sửa, xóa; luôn tính bước 1 trước bước 2, bước 2 trước bước 3\.  
- [ ] 2.3: SP1 có JOIN, WHERE, ORDER BY; SP2 có JOIN, hàm tổng hợp, WHERE, GROUP BY, HAVING, ORDER BY; cả hai nhận tham số.  
- [ ] 2.4: mỗi hàm có đủ kiểm tra tham số, câu truy vấn, cursor, IF hoặc vòng lặp.  
- [ ] 3.1: thêm, sửa, xóa chỉ đi qua SP 2.1; câu báo lỗi của SP hiện nguyên văn.  
- [ ] 3.2: danh sách lấy từ SP1 với tham số người dùng nhập; có tìm kiếm, sắp xếp, sửa, xóa.  
- [ ] 3.3: có ít nhất một SP hoặc hàm khác chạy từ giao diện.  
- [ ] App kết nối thật vào DB, không có dữ liệu giả viết cứng trong code.

## **Lịch làm**

Lịch theo các mốc trong file phân công của nhóm. Hạn nội bộ là 30/11, còn 6 ngày dự phòng trước hạn nộp LMS 6/12 của lớp A01.

| Ngày | Việc | Ai |
| :---- | :---- | :---- |
| 23/11 | Chốt contract lược đồ, SQL, API; mỗi người commit file trống của mình | 1A, 2C, 3A; cả nhóm |
| 24–25/11 | Tạo bảng, dữ liệu mẫu, run\_all.sql | 1A |
| 25–26/11 | Trigger tự tính tiền (2.2.2) | 1A |
| 24–27/11 | Các đối tượng SQL của Phần 2 | 2A, 2B, 2C |
| 24–26/11 | SP danh sách, Hàm 2 | 3A, 3B |
| 24–27/11 | Backend, frontend | 3A, 3B |
| 27/11 | Đóng băng tính năng: không thêm chức năng mới | Cả nhóm |
| 28–29/11 | Ghép toàn hệ thống, kiểm thử từ giao diện đến DB | 3A |
| 28–30/11 | Báo cáo, kịch bản demo | 1A |
| 30/11 | Hạn nội bộ | Cả nhóm |
| 6/12 | Hạn nộp LMS lớp A01 | Cả nhóm |

## **Kịch bản demo vấn đáp**

Khoảng 10 phút, đi theo đúng luồng nghiệp vụ:

1. 1A dựng lại DB từ run\_all.sql để chứng minh script chạy được từ DB trống.  
2. 2A thêm trên app một phiên bản topping có dung tích để thấy lỗi SC04, rồi sửa lại cho đúng.  
3. 3A và 3B lọc theo danh mục cha để thấy cả danh mục con, sắp xếp theo giá, rồi thử xóa một phiên bản đã bán và bị chặn. 2A giải thích vì sao bị chặn (SC20).  
4. 2B chạy hai ca lỗi SC21: topping gắn vào topping, và 3 phần cho 2 ly.  
5. 1A sửa số lượng một dòng đơn và in ba cột tiền trước và sau, dùng ví dụ 87.000 đ ở mục 3.7 BTL1.  
6. 2B chạy thống kê với hai ngưỡng HAVING khác nhau; 2C tra hạng của khách mua 3 tháng liên tiếp.  
7. 3B tra Hàm 2 cho một đơn trực tuyến đã hủy và một đơn COD giao thất bại, để thấy hai kết quả khác nhau theo SC16.

Mỗi người chuẩn bị trả lời ba câu cho mọi đối tượng, không chỉ phần của mình:

* Nó dùng để làm gì, ứng với SC nào của BTL1?  
* Thao tác hoặc tham số nào làm nó chạy?  
* Vì sao không làm bằng CHECK (với trigger), hoặc bằng SUM (với hàm có cursor)?

Đề trừ điểm cả người đó lẫn cả nhóm nếu một thành viên không giải thích được phần của người khác.

[image1]: <data:image/png;base64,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>