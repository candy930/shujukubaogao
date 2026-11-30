-- 故障模拟 + 还原 + 核对（单连接一次执行完，避免 SINGLE_USER 连接抢占）
USE ClothingSalesDB;
GO

PRINT '========== 步骤A：故障前 sale_item 行数（记住这个数字）==========';
SELECT COUNT(*) AS 故障前销售明细数 FROM sale_item;
GO

PRINT '========== 步骤B：模拟故障，删除全部销售明细 ==========';
DELETE FROM sale_item;
SELECT COUNT(*) AS 删除后行数_应为0 FROM sale_item;
GO

PRINT '========== 步骤C：切单用户，准备还原 ==========';
USE master;
GO
ALTER DATABASE ClothingSalesDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO

PRINT '========== 步骤C1：还原完整备份（NORECOVERY）==========';
RESTORE DATABASE ClothingSalesDB
FROM DISK = N'D:\SQLBackup\ClothingSalesDB_Full.bak'
WITH NORECOVERY, REPLACE;
GO

PRINT '========== 步骤C2：还原差异备份（NORECOVERY）==========';
RESTORE DATABASE ClothingSalesDB
FROM DISK = N'D:\SQLBackup\ClothingSalesDB_Diff.bak'
WITH NORECOVERY;
GO

PRINT '========== 步骤C3：还原日志备份（RECOVERY，数据库上线）==========';
RESTORE LOG ClothingSalesDB
FROM DISK = N'D:\SQLBackup\ClothingSalesDB_Log.bak'
WITH RECOVERY;
GO

ALTER DATABASE ClothingSalesDB SET MULTI_USER;
GO

PRINT '========== 步骤D：恢复后核对，行数应与故障前一致 ==========';
USE ClothingSalesDB;
GO
SELECT COUNT(*) AS 恢复后销售明细数_应等于故障前 FROM sale_item;
GO

PRINT '========== 备份恢复演练完成 ==========';
GO
