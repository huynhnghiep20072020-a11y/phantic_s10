-- 1. TẠO CẤU TRÚC BẢNG (Theo đúng thiết kế của đề bài)
CREATE TABLE Pharmacy_Inventory (
    Inventory_ID INT AUTO_INCREMENT PRIMARY KEY,
    Drug_Name VARCHAR(255),
    Batch_Number VARCHAR(50),
    Expiry_Date DATE,
    Quantity INT
);
-- 2. TRIỂN KHAI INDEX 
-- (Trong thực tế, ta chỉ chọn 1 trong 2 cách, nhưng để phân tích ta viết cả 2)


-- Cách 1: Đánh 2 Index đơn độc lập
CREATE INDEX idx_drug_name ON Pharmacy_Inventory(Drug_Name);
CREATE INDEX idx_expiry_date ON Pharmacy_Inventory(Expiry_Date);

-- Cách 2: Đánh 1 Composite Index (Chỉ mục kết hợp đa cột)
CREATE INDEX idx_composite_drug_expiry ON Pharmacy_Inventory(Drug_Name, Expiry_Date);

-- 3. SỬ DỤNG EXPLAIN ĐỂ PHÂN TÍCH
-- Y tá tìm kiếm thuốc Paracetamol để xuất kho các lô hết hạn trước ngày 31/12/2026
EXPLAIN SELECT * FROM Pharmacy_Inventory 
WHERE Drug_Name = 'Paracetamol' AND Expiry_Date <= '2026-12-31';

-- ĐỂ TEST ĐỀ XUẤT FULL-TEXT SEARCH:
ALTER TABLE Pharmacy_Inventory ADD FULLTEXT idx_fulltext_drugname (Drug_Name);
EXPLAIN SELECT * FROM Pharmacy_Inventory 
WHERE MATCH(Drug_Name) AGAINST('Paracetamol' IN BOOLEAN MODE);