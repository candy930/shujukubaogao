-- ============================================================
-- 服装销售管理系统 —— 边界测试 B01-B08（只检验约束，不插入演示数据）
-- 从 02-测试数据与边界测试.sql 第二部分单独提取，可安全重复执行
-- ============================================================
USE ClothingSalesDB;
GO

DECLARE @msg NVARCHAR(300);

-- B01：违反 NOT NULL（员工姓名不能为空）
BEGIN TRY
    INSERT INTO employee(name, login_name, password, role) VALUES (NULL,'test1','x','管理员');
    PRINT '测试1 失败：空值未被拒绝';
END TRY
BEGIN CATCH
    PRINT '测试1 通过：违反 NOT NULL 被拒绝 -> ' + ERROR_MESSAGE();
END CATCH;
GO

-- B02：违反 UNIQUE（登录名重复）
BEGIN TRY
    INSERT INTO employee(name, login_name, password, role) VALUES ('测试','admin','x','采购员');
    PRINT '测试2 失败：重复登录名未被拒绝';
END TRY
BEGIN CATCH
    PRINT '测试2 通过：违反 UNIQUE 被拒绝 -> ' + ERROR_MESSAGE();
END CATCH;
GO

-- B03：违反 CHECK（库存量不能为负）
BEGIN TRY
    UPDATE product_sku SET stock_qty = -1 WHERE sku_id = 1;
    PRINT '测试3 失败：负库存未被拒绝';
END TRY
BEGIN CATCH
    PRINT '测试3 通过：违反 CHECK(stock_qty>=0) 被拒绝 -> ' + ERROR_MESSAGE();
END CATCH;
GO

-- B04：违反 CHECK（折扣超出 0..1）
BEGIN TRY
    INSERT INTO sale_order(employee_id, discount, status) VALUES (3, 1.50, '草稿');
    PRINT '测试4 失败：非法折扣未被拒绝';
END TRY
BEGIN CATCH
    PRINT '测试4 通过：违反 CHECK(0<=discount<=1) 被拒绝 -> ' + ERROR_MESSAGE();
END CATCH;
GO

-- B05：违反外键（引用不存在的分类号）
BEGIN TRY
    INSERT INTO product(style_code, product_name, category_id, standard_price)
    VALUES ('X999','测试商品', 999, 10.00);
    PRINT '测试5 失败：非法外键未被拒绝';
END TRY
BEGIN CATCH
    PRINT '测试5 通过：违反外键约束被拒绝 -> ' + ERROR_MESSAGE();
END CATCH;
GO

-- B06：违反主键（重复主键）
BEGIN TRY
    INSERT INTO category(category_id, category_name) VALUES (1, '重复分类');
    PRINT '测试6 失败：重复主键未被拒绝';
END TRY
BEGIN CATCH
    PRINT '测试6 通过：违反主键约束被拒绝 -> ' + ERROR_MESSAGE();
END CATCH;
GO

-- B07：违反 CHECK（尺码非法）
BEGIN TRY
    INSERT INTO product_sku(product_id, color, size, purchase_price, sale_price)
    VALUES (1,'红色','XXS', 40.00, 99.00);
    PRINT '测试7 失败：非法尺码未被拒绝';
END TRY
BEGIN CATCH
    PRINT '测试7 通过：违反 CHECK(size) 被拒绝 -> ' + ERROR_MESSAGE();
END CATCH;
GO

-- B08：超长字符串（VARCHAR 超长报错）
BEGIN TRY
    INSERT INTO supplier(supplier_name) VALUES (REPLICATE('超', 60));
    PRINT '测试8 失败：超长字符串未被拒绝';
END TRY
BEGIN CATCH
    PRINT '测试8 通过：超长字符串被拒绝 -> ' + ERROR_MESSAGE();
END CATCH;
GO

PRINT '边界测试执行完毕（预期 8 条全部通过）。';
GO
