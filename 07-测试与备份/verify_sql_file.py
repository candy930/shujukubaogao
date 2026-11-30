# -*- coding: utf-8 -*-
"""
通用 SQL 文件验证器：读取指定 .sql 文件，按 GO 拆批后用 pyodbc 真实执行，
逐批打印 SQL Server 返回的 PRINT 消息，用来确认 SSMS 里一次跑通。
用法：python verify_sql_file.py 文件名.sql
说明：SSMS 的 GO 不是 T-SQL 语句，只是批分隔符，pyodbc 不认识，所以这里手动按行拆分。
"""
import os
import sys
import pyodbc

# 文件名通过命令行参数传入；不传则给出提示
if len(sys.argv) < 2:
    print("用法：python verify_sql_file.py 文件名.sql")
    sys.exit(1)

SQL_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), sys.argv[1])

CONN_STR = (
    "DRIVER={ODBC Driver 17 for SQL Server};"
    "SERVER=.\\SQLEXPRESS;"
    "DATABASE=ClothingSalesDB;"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;"
    "Encrypt=no;"
)

def split_batches(sql_text):
    """按整行 GO 把脚本拆成多个批次，忽略空批次。"""
    batches = []
    current = []
    for line in sql_text.splitlines():
        if line.strip().upper() == "GO":
            batch = "\n".join(current).strip()
            if batch:
                batches.append(batch)
            current = []
        else:
            current.append(line)
    tail = "\n".join(current).strip()
    if tail:
        batches.append(tail)
    return batches

def main():
    with open(SQL_FILE, "r", encoding="utf-8") as f:
        sql_text = f.read()

    batches = split_batches(sql_text)
    print("验证文件：%s" % sys.argv[1])
    print("共拆出 %d 个批次" % len(batches))

    # autocommit=True：让脚本里的 BEGIN TRAN/ROLLBACK 自己管事务，连接不额外开事务
    conn = pyodbc.connect(CONN_STR, autocommit=True)
    cursor = conn.cursor()
    for i, batch in enumerate(batches, 1):
        print("\n===== 批次 %d =====" % i)
        cursor.execute(batch)
        # 一个批次含多条语句，会产生多个结果集；CATCH 里的 PRINT 要靠
        # nextset() 逐段推进后才会出现在 messages 中，这里循环取全。
        while True:
            for msg in cursor.messages:
                print(msg[1])
            if not cursor.nextset():
                break
        for msg in cursor.messages:
            print(msg[1])
    cursor.close()
    conn.close()

if __name__ == "__main__":
    main()
