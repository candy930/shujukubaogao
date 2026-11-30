-- ============================================================
-- 服装销售管理系统 —— 采购模块专属边界测试 P-B01~P-B05
-- 与公共 B01-B08 独立编号、不撞号；只验证采购两张表的约束，不写入演示数据。
-- 可安全重复执行：P-B01/P-B03/P-B04 在临时采购单上测试并整体回滚，P-B02/P-B05 用不存在值被外键拒绝。
-- 在 SSMS 中直接执行，消息栏会打印 5 条“通过”。
-- ============================================================
USE ClothingSalesDB;
GO

-- 取真实存在的外键参考值，避免依赖固定编号
DECLARE @sku INT = (SELECT TOP 1 sku_id FROM product_sku);
DECLARE @emp INT = (SELECT TOP 1 employee_id FROM employee);
DECLARE @sup INT = (SELECT TOP 1 supplier_id FROM supplier);
PRINT '参考值：规格=' + CAST(@sku AS VARCHAR) + ' 员工='
      + CAST(@emp AS VARCHAR) + ' 供应商=' + CAST(@sup AS VARCHAR);

-- ---------- 事务内：临时采购单，测 P-B01 数量、P-B04 单价、P-B03 唯一，最后回滚 ----------
BEGIN TRAN;
  -- 用表变量接收 OUTPUT 返回的临时单号，不依赖 SCOPE_IDENTITY
  DECLARE @id TABLE (id INT);
  INSERT INTO purchase_order(supplier_id, employee_id, status)
  OUTPUT INSERTED.purchase_order_id INTO @id
  VALUES (@sup, @emp, '草稿');
  DECLARE @tmp_po INT = (SELECT TOP 1 id FROM @id);
  PRINT '已建临时采购单：' + CAST(@tmp_po AS VARCHAR) + '（事务结束后回滚，不留痕）';

  -- P-B01：CHECK(quantity>0)，数量 0 应被拒绝；临时单内无此规格，不会先撞唯一约束
  BEGIN TRY
    INSERT INTO purchase_item(purchase_order_id, sku_id, quantity, unit_price, subtotal)
    VALUES (@tmp_po, @sku, 0, 10.00, 0);
    PRINT 'P-B01 失败：数量 0 未被拒绝';
  END TRY
  BEGIN CATCH
    PRINT 'P-B01 通过：CHECK(quantity>0) 拒绝 -> ' + ERROR_MESSAGE();
  END CATCH;

  -- P-B04：CHECK(unit_price>=0)，负单价应被拒绝；上一条失败未写入，不撞唯一
  BEGIN TRY
    INSERT INTO purchase_item(purchase_order_id, sku_id, quantity, unit_price, subtotal)
    VALUES (@tmp_po, @sku, 1, -1.00, -1.00);
    PRINT 'P-B04 失败：负单价未被拒绝';
  END TRY
  BEGIN CATCH
    PRINT 'P-B04 通过：CHECK(unit_price>=0) 拒绝 -> ' + ERROR_MESSAGE();
  END CATCH;

  -- P-B03：唯一约束 uq_pi_order_sku，先成功插一条，再插同单同规格重复，应被拒绝
  INSERT INTO purchase_item(purchase_order_id, sku_id, quantity, unit_price, subtotal)
  VALUES (@tmp_po, @sku, 1, 10.00, 10.00);
  BEGIN TRY
    INSERT INTO purchase_item(purchase_order_id, sku_id, quantity, unit_price, subtotal)
    VALUES (@tmp_po, @sku, 2, 10.00, 20.00);
    PRINT 'P-B03 失败：重复明细未被拒绝';
  END TRY
  BEGIN CATCH
    PRINT 'P-B03 通过：唯一约束 uq_pi_order_sku 拒绝 -> ' + ERROR_MESSAGE();
  END CATCH;
ROLLBACK TRAN;   -- 回滚临时采购单和全部明细，不留任何数据
PRINT '事务已回滚，临时数据已清除。';
GO

-- 修正说明：GO 会结束当前批次，上一批里 DECLARE 的 @emp 到此已经失效，
-- 而下面 P-B05 还要引用它，所以在新批次开头重新取一次真实员工号。
DECLARE @emp INT = (SELECT TOP 1 employee_id FROM employee);

-- ---------- 独立测试两个外键，用不存在值，不撞唯一 ----------
-- P-B02：明细引用不存在规格，外键 fk_pi_sku 应拒绝（用真实采购单 1）
BEGIN TRY
  INSERT INTO purchase_item(purchase_order_id, sku_id, quantity, unit_price, subtotal)
  VALUES (1, 999999, 1, 10.00, 10.00);
  PRINT 'P-B02 失败：不存在规格未被拒绝';
END TRY
BEGIN CATCH
  PRINT 'P-B02 通过：外键 fk_pi_sku 拒绝 -> ' + ERROR_MESSAGE();
END CATCH;

-- P-B05：采购单引用不存在供应商，外键 fk_po_supplier 应拒绝
BEGIN TRY
  INSERT INTO purchase_order(supplier_id, employee_id, status)
  VALUES (999999, @emp, '草稿');
  PRINT 'P-B05 失败：不存在供应商未被拒绝';
END TRY
BEGIN CATCH
  PRINT 'P-B05 通过：外键 fk_po_supplier 拒绝 -> ' + ERROR_MESSAGE();
END CATCH;
GO

PRINT '采购专属边界测试执行完毕（预期 P-B01~P-B05 全部通过）。';
GO
