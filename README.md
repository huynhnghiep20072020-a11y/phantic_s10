# phantic_s10
# BÁO CÁO PHÂN TÍCH HIỆU NĂNG: TỐI ƯU HÓA KHO DƯỢC PHẨM

## 1. Phân tích sự khác biệt giữa Index đơn lẻ và Composite Index
* **Khi dùng 2 Index đơn lẻ (`idx_drug_name` và `idx_expiry_date`):** MySQL thường chỉ có thể sử dụng **MỘT** Index hiệu quả nhất cho một truy vấn (thường nó sẽ chọn index của `Drug_Name`). Sau khi dùng Index để lọc ra tập hợp các lô thuốc tên 'Paracetamol', nó vẫn phải vào bảng vật lý để duyệt qua từng dòng xem `Expiry_Date` có thỏa mãn điều kiện sắp hết hạn hay không. Điều này làm tốn một bước lọc thủ công.
* **Khi dùng Composite Index (`idx_composite_drug_expiry`):** Cây B-Tree được sắp xếp phân cấp theo `Drug_Name` trước, sau đó sắp xếp theo `Expiry_Date`. MySQL sẽ tra thẳng vào "ngăn" chứa Paracetamol, và ngay trong ngăn đó, các lô thuốc đã được sắp xếp sẵn theo trình tự thời gian. Khi dùng `EXPLAIN`, ta sẽ thấy cột `type` hiển thị là `range` hoặc `ref`, cột `rows` (số dòng phải quét) giảm xuống mức tối thiểu, kết quả trả về trong tích tắc.

## 2. Giải thích hiện tượng Index bị "vô hiệu hóa" với `LIKE '%keyword%'`
Cấu trúc Index mặc định của các hệ quản trị CSDL quan hệ là **B-Tree** (Cây nhị phân tìm kiếm cân bằng). Cây B-Tree nguyên thủy hoạt động dựa trên cơ chế so sánh giá trị từ trái sang phải (tương tự như cách con người tra từ điển từ chữ A đến chữ Z). 
Khi thực hiện lệnh `WHERE Drug_Name LIKE '%cetamol%'` (có dấu `%` nằm ở đầu):
* Hệ thống hoàn toàn không biết ký tự đầu tiên của từ là gì (A, B hay Z) để quyết định đi xuống nhánh nào của cây B-Tree.
* Do không thể định vị được hướng đi, Index bị **vô hiệu hóa hoàn toàn**. Hệ thống buộc phải rơi vào trạng thái tồi tệ nhất là **Full Table Scan** (quét toàn bộ 2 triệu dòng của bảng để so khớp chuỗi), dẫn đến tình trạng treo máy hoặc timeout.

## 3. Đề xuất giải pháp khắc phục tối ưu tìm kiếm theo tên
Để giải quyết bài toán nhân viên kho nhớ mang máng tên thuốc và gõ từ khóa tự do, ta có 2 phương án:

**Giải pháp 1: Tối ưu lại cấu trúc LIKE (Tiết kiệm tài nguyên nhất)**
* Áp dụng nguyên tắc "Bám rễ bên trái": Giáo dục nhân viên thao tác hoặc tinh chỉnh phía Frontend để luôn đẩy tiền tố lên trước.
* Chuyển câu lệnh thành: `WHERE Drug_Name LIKE 'Para%'` (Chỉ dùng ký tự `%` ở cuối). Vì chữ 'P' đứng đầu, B-Tree Index sẽ lập tức tìm đến nhánh chữ P và thực hiện quét phạm vi (Index Range Scan) vô cùng nhanh chóng.

**Giải pháp 2: Chuyển sang Full-text Search (Trải nghiệm người dùng tốt nhất)**
* Nếu bắt buộc phải hỗ trợ tìm kiếm từ khóa ở giữa (Ví dụ gõ 'mol' để ra 'Paracetamol'). Ta sẽ từ bỏ Regular Index và sử dụng **Full-text Index**.
* **Thực thi:** `ALTER TABLE Pharmacy_Inventory ADD FULLTEXT (Drug_Name);`
* Cập nhật câu lệnh truy vấn sử dụng hàm MATCH: `SELECT * FROM Pharmacy_Inventory WHERE MATCH(Drug_Name) AGAINST('cetamol*' IN BOOLEAN MODE);`
* **Ưu điểm:** Full-text Index hoạt động theo cơ chế Inverted Index (tương tự Google Search), nó bóc tách tên thuốc thành các token độc lập, giúp việc tra cứu chuỗi ký tự diễn ra với tốc độ cực kỳ cao mà không sợ bị vô hiệu hóa.
