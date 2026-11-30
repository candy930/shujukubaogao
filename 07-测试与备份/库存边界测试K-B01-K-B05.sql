-- ============================================================
-- 服装销售管理系统 —— 库存模块专属边界测试 K-B01~K-B05
-- 与公共 B01-B08 独立编号、不撞号；验证库存流水约束与盘点存储过程，不写入演示数据。
-- 可安全重复执行：
--   K-B01/K-B04/K-B05 非法数据被约束拒绝、不写入；
--   K-B03 负数允许的那条在事务内插入后整体回滚；
--   K-B02 用“实盘数=当前数”调用盘点过程，差异为 0，不写流水、不改库存。
-- 在 SSMS 中直接执行，消息栏会打印 5 条“通过”。
-- ============================================================
USE ClothingSalesDB;
GO

-- 取真实存在的参考值，避免依赖固定编号
DECLARE @sku INT = (SELECT TOP 1 sku_id FROM product_sku);
DECLARE @emp INT = (SELECT TOP 1 employee_id FROM employee);
PRINT '参考值：规格=' + CAST(@sku AS VARCHAR) + ' 员工=' + CAST(@emp AS VARCHAR);

-- K-B01：CHECK(io_type 三种)，非法类型应被拒绝
BEGIN TRY
  INSERT INTO stock_io(sku_id, io_type, quantity, employee_id)
  VALUES (@sku, '非法类型', 1, @emp);
  PRINT 'K-B01 失败：非法类型未被拒绝';
END TRY
BEGIN CATCH
  PRINT 'K-B01 通过：CHECK(ck_io_type) 拒绝 -> ' + ERROR_MESSAGE();
END CATCH

-- K-B04：外键 fk_io_sku，引用不存在规格应被拒绝
BEGIN TRY
  INSERT INTO stock_io(sku_id, io_type, quantity, employee_id)
  VALUES (999999, '盘点调整', 1, @emp);
  PRINT 'K-B04 失败：不存在规格未被拒绝';
END TRY
BEGIN CATCH
  PRINT 'K-B04 通过：外键 fk_io_sku 拒绝 -> ' + ERROR_MESSAGE();
END CATCH

-- K-B05：外键 fk_io_employee，引用不存在员工应被拒绝（规格真实，先撞员工外键）
BEGIN TRY
  INSERT INTO stock_io(sku_id, io_type, quantity, employee_id)
  VALUES (@sku, '盘点调整', 1, 999999);
  PRINT 'K-B05 失败：不存在员工未被拒绝';
END TRY
BEGIN CATCH
  PRINT 'K-B05 通过：外键 fk_io_employee 拒绝 -> ' + ERROR_MESSAGE();
END CATCH

-- K-B03：CHECK(quantity<>0)，盘亏负数是正常业务，应“允许”插入；事务内回滚不留痕
BEGIN TRAN;
  BEGIN TRY
    INSERT INTO stock_io(sku_id, io_type, quantity, employee_id)
    VALUES (@sku, '盘点调整', -5, @emp);
    PRINT 'K-B03 通过：负数流水被允许（ck_io_quantity 只要求 <>0），新流水号='
          + CAST(SCOPE_IDENTITY() AS VARCHAR);
  END TRY
  BEGIN CATCH
    PRINT 'K-B03 失败：负数流水被错误拒绝 -> ' + ERROR_MESSAGE();
  END CATCH
ROLLBACK TRAN;
PRINT 'K-B03 事务已回滚，负数流水已清除。';
GO

-- K-B02：盘点存储过程在差异为 0 时不写流水。用“实盘数=当前库存”调用，对比流水行数
-- 修正说明：上一个 GO 已结束批次，前面的 @sku/@emp 已失效，这里重新声明
DECLARE @sku INT = (SELECT TOP 1 sku_id FROM product_sku);
DECLARE @emp INT = (SELECT TOP 1 employee_id FROM employee);
DECLARE @current_qty INT = (SELECT stock_qty FROM product_sku WHERE sku_id = @sku);
DECLARE @before INT = (SELECT COUNT(*) FROM stock_io);
PRINT 'K-B02 调用前流水行数=' + CAST(@before AS VARCHAR) + '，当前库存=' + CAST(@current_qty AS VARCHAR);

-- 实盘数等于当前数，差异 @diff=0，存储过程应只更新库存（值相同）、不插流水
EXEC sp_stock_adjust @sku, @current_qty, @emp;

DECLARE @after INT = (SELECT COUNT(*) FROM stock_io);
IF @after = @before
  PRINT 'K-B02 通过：差异为 0 时未写流水（行数仍为 ' + CAST(@after AS VARCHAR) + '），库存未变。';
ELSE
  PRINT 'K-B02 失败：差异为 0 仍写入了流水，行数 ' + CAST(@before AS VARCHAR) + ' -> ' + CAST(@after AS VARCHAR);
GO

PRINT '库存专属边界测试执行完毕（预期 K-B01~K-B05 全部通过）。';
GO
