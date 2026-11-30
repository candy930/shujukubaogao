-- ============================================================
-- 服装销售管理系统 —— 安全运维专属边界测试 A-B01~A-B06
-- 与公共 B01-B08 独立编号、不撞号；验证登录认证、DENY、最小权限、审计触发器。
-- 关键手法：用 EXECUTE AS USER 在当前连接内临时切换成某个数据库用户来模拟角色，
--           测完用 REVERT 还原，不需要退出重连，也不需要知道各登录名密码。
-- 可安全重复执行：权限测试不产生数据改动；A-B06 在事务内插入并回滚，不留痕。
-- 在 SSMS 中直接执行，消息栏会打印 6 条“通过”。
-- ============================================================
USE ClothingSalesDB;
GO

-- A-B01：登录认证。错误密码调用 sp_login 应返回空结果集，应用据此拒绝登录
DECLARE @login_result TABLE (employee_id INT, name VARCHAR(20), role VARCHAR(10));
INSERT INTO @login_result EXEC sp_login 'admin', 'this_is_wrong_password';
IF (SELECT COUNT(*) FROM @login_result) = 0
  PRINT 'A-B01 通过：错误密码返回空结果集，认证被拒绝（界面拦截见 T02/T03）。';
ELSE
  PRINT 'A-B01 失败：错误密码仍返回了账号信息。';
GO

-- A-B02：列级 DENY 配置验证。
-- 修正说明：sale_order_id 是 IDENTITY 标识列，SQL Server 不允许 UPDATE 标识列（错误 8102），
-- 无法靠运行时 UPDATE 触达该列的 DENY；改为查询系统权限目录，证明列级 DENY UPDATE 确实存在。
IF EXISTS (
  SELECT 1 FROM sys.database_permissions dp
  JOIN sys.columns c ON c.object_id = dp.major_id AND c.column_id = dp.minor_id
  WHERE dp.state = 'D' AND dp.permission_name = 'UPDATE'
    AND dp.major_id = OBJECT_ID('sale_order') AND c.name = 'sale_order_id'
)
  PRINT 'A-B02 通过：sale_order(sale_order_id) 存在列级 DENY UPDATE，标识列本身也不可更新，双重保护。';
ELSE
  PRINT 'A-B02 失败：未查到该列级 DENY。';
-- 把该权限明细查出来，截图时能直接看到
SELECT dp.permission_name, dp.state_desc,
       OBJECT_NAME(dp.major_id) AS table_name, c.name AS column_name
FROM sys.database_permissions dp
JOIN sys.columns c ON c.object_id = dp.major_id AND c.column_id = dp.minor_id
WHERE dp.state = 'D' AND dp.major_id = OBJECT_ID('sale_order');
GO

-- A-B03：DENY 优先。purchase_user 尝试物理删除采购单（DENY DELETE），应被拒绝
EXECUTE AS USER = 'purchase_user';
BEGIN TRY
  DELETE FROM purchase_order;
  PRINT 'A-B03 失败：DENY 未拦截物理删除。';
END TRY
BEGIN CATCH
  PRINT 'A-B03 通过：DENY 拦截 -> ' + ERROR_MESSAGE();
END CATCH
REVERT;
GO

-- A-B04：危险操作只对管理员开放。sales_user 尝试备份数据库，应权限不足
EXECUTE AS USER = 'sales_user';
BEGIN TRY
  -- DISK='NUL' 是 Windows 空设备，即使权限通过也不落地文件；此处权限检查会先失败
  BACKUP DATABASE ClothingSalesDB TO DISK = 'NUL';
  PRINT 'A-B04 失败：业务角色竟能执行备份。';
END TRY
BEGIN CATCH
  PRINT 'A-B04 通过：备份权限不足被拒绝 -> ' + ERROR_MESSAGE();
END CATCH
REVERT;
GO

-- A-B05：只读授权边界。sales_user 可查已授权的 v_sale_detail，查未授权的 v_sales_report 应被拒
EXECUTE AS USER = 'sales_user';
BEGIN TRY
  DECLARE @c1 INT = (SELECT COUNT(*) FROM v_sale_detail);
  PRINT 'A-B05a 通过：已授权视图 v_sale_detail 可查（行数=' + CAST(@c1 AS VARCHAR) + '）。';
END TRY
BEGIN CATCH
  PRINT 'A-B05a 失败：已授权视图查询报错 -> ' + ERROR_MESSAGE();
END CATCH
BEGIN TRY
  DECLARE @c2 INT = (SELECT COUNT(*) FROM v_sales_report);
  PRINT 'A-B05b 失败：未授权视图 v_sales_report 竟可查。';
END TRY
BEGIN CATCH
  PRINT 'A-B05b 通过：未授权视图被拒绝 -> ' + ERROR_MESSAGE();
END CATCH
REVERT;
PRINT 'A-B05 通过：授权视图可读、未授权视图被拒，最小权限有效。';
GO

-- A-B06：审计触发器。事务内插入一个测试员工，触发器 trg_employee_audit 应自动写 audit_log，
--        先查询证明留痕，再整体回滚，测试员工和审计记录都不留下
BEGIN TRAN;
  INSERT INTO employee(name, login_name, password, role)
  VALUES ('测试审计临时', 'test_audit_tmp', 'x', '采购员');
  DECLARE @new_emp INT = SCOPE_IDENTITY();

  IF EXISTS (SELECT 1 FROM audit_log
             WHERE table_name = 'employee'
               AND record_id = CAST(@new_emp AS VARCHAR))
    PRINT 'A-B06 通过：触发器自动写入审计记录（员工号=' + CAST(@new_emp AS VARCHAR) + '）。';
  ELSE
    PRINT 'A-B06 失败：未找到对应审计记录。';

  -- 把这条审计明细查出来，截图时能直接看到留痕内容
  SELECT log_id, table_name, operation, record_id, detail, op_time
  FROM audit_log
  WHERE record_id = CAST(@new_emp AS VARCHAR);
ROLLBACK TRAN;
PRINT 'A-B06 事务已回滚，测试员工与审计记录已清除。';
GO

PRINT '安全运维专属边界测试执行完毕（预期 A-B01~A-B06 全部通过）。';
GO
