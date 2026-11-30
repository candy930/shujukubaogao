-- ============================================================
-- 服装销售管理系统 —— 销售模块专属边界测试 S-B01~S-B04
-- 与公共 B01-B08 独立编号、不撞号；只验证销售两张表的约束，不写入演示数据。
-- 可安全重复执行：临时销售单整体回滚，外键项用不存在值被拒绝。
-- 口径说明：
--   S-B05“金额填非数字”属前端 Tkinter 输入校验，不在 SQL 层测试；
--   S-B06“重复销售单号”与公共 B06（重复主键）同原理，公共脚本已覆盖，不重复。
-- 在 SSMS 中直接执行，消息栏会打印 4 条“通过”。
-- ============================================================
USE ClothingSalesDB;
GO

-- 取真实存在的参考值，避免依赖固定编号
DECLARE @sku INT = (SELECT TOP 1 sku_id FROM product_sku);
DECLARE @emp INT = (SELECT TOP 1 employee_id FROM employee);
DECLARE @real_so INT = (SELECT TOP 1 sale_order_id FROM sale_order);
PRINT '参考值：规格=' + CAST(@sku AS VARCHAR) + ' 员工='
      + CAST(@emp AS VARCHAR) + ' 真实销售单=' + CAST(@real_so AS VARCHAR);

-- S-B01：CHECK(0<=discount<=1)，折扣 1.2 应被拒绝（该 INSERT 失败即不写入）
BEGIN TRY
  INSERT INTO sale_order(employee_id, discount, status)
  VALUES (@emp, 1.20, '草稿');
  PRINT 'S-B01 失败：折扣 1.2 未被拒绝';
END TRY
BEGIN CATCH
  PRINT 'S-B01 通过：CHECK(ck_so_discount) 拒绝 -> ' + ERROR_MESSAGE();
END CATCH

-- ---------- 事务内：临时销售单，测 S-B02 数量、S-B04 唯一，最后回滚 ----------
BEGIN TRAN;
  DECLARE @id TABLE (id INT);
  INSERT INTO sale_order(employee_id, status)
  OUTPUT INSERTED.sale_order_id INTO @id
  VALUES (@emp, '草稿');
  DECLARE @tmp_so INT = (SELECT TOP 1 id FROM @id);
  PRINT '已建临时销售单：' + CAST(@tmp_so AS VARCHAR) + '（事务结束后回滚，不留痕）';

  -- S-B02：CHECK(quantity>0)，数量 0 应被拒绝；临时单内无此规格，不会先撞唯一约束
  BEGIN TRY
    INSERT INTO sale_item(sale_order_id, sku_id, quantity, unit_price, subtotal)
    VALUES (@tmp_so, @sku, 0, 10.00, 0);
    PRINT 'S-B02 失败：数量 0 未被拒绝';
  END TRY
  BEGIN CATCH
    PRINT 'S-B02 通过：CHECK(ck_si_quantity) 拒绝 -> ' + ERROR_MESSAGE();
  END CATCH

  -- 先成功插一条，为 S-B04 制造已存在的同单同规格记录
  INSERT INTO sale_item(sale_order_id, sku_id, quantity, unit_price, subtotal)
  VALUES (@tmp_so, @sku, 1, 10.00, 10.00);

  -- S-B04：唯一约束 uq_si_order_sku，同单同规格重复应被拒绝
  BEGIN TRY
    INSERT INTO sale_item(sale_order_id, sku_id, quantity, unit_price, subtotal)
    VALUES (@tmp_so, @sku, 2, 10.00, 20.00);
    PRINT 'S-B04 失败：重复明细未被拒绝';
  END TRY
  BEGIN CATCH
    PRINT 'S-B04 通过：唯一约束 uq_si_order_sku 拒绝 -> ' + ERROR_MESSAGE();
  END CATCH
ROLLBACK TRAN;   -- 回滚临时销售单和全部明细，不留任何数据
PRINT '事务已回滚，临时数据已清除。';
GO

-- S-B03：明细引用不存在规格，外键 fk_si_sku 应拒绝（用真实销售单，不撞唯一）
BEGIN TRY
  INSERT INTO sale_item(sale_order_id, sku_id, quantity, unit_price, subtotal)
  VALUES ((SELECT TOP 1 sale_order_id FROM sale_order), 999999, 1, 10.00, 10.00);
  PRINT 'S-B03 失败：不存在规格未被拒绝';
END TRY
BEGIN CATCH
  PRINT 'S-B03 通过：外键 fk_si_sku 拒绝 -> ' + ERROR_MESSAGE();
END CATCH
GO

PRINT '销售专属边界测试执行完毕（预期 S-B01~S-B04 全部通过）。';
GO
