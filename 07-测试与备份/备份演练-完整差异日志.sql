-- 备份演练：完整 + 差异 + 日志（覆盖旧备份，基线为最新数据）
USE master;
GO
ALTER DATABASE ClothingSalesDB SET RECOVERY FULL;
GO

PRINT '========== 1. 开始完整备份 ==========';
BACKUP DATABASE ClothingSalesDB
TO DISK = N'D:\SQLBackup\ClothingSalesDB_Full.bak'
WITH INIT, NAME = N'完整备份-基线', STATS = 25;
GO

PRINT '========== 2. 开始差异备份 ==========';
BACKUP DATABASE ClothingSalesDB
TO DISK = N'D:\SQLBackup\ClothingSalesDB_Diff.bak'
WITH INIT, DIFFERENTIAL, NAME = N'差异备份', STATS = 25;
GO

PRINT '========== 3. 开始日志备份 ==========';
BACKUP LOG ClothingSalesDB
TO DISK = N'D:\SQLBackup\ClothingSalesDB_Log.bak'
WITH INIT, NAME = N'日志备份', STATS = 25;
GO

PRINT '========== 完整/差异/日志三个备份全部完成 ==========';
GO
