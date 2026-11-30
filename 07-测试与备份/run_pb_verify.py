# -*- coding: utf-8 -*-
"""
run_pb_verify.py —— 用 pyodbc 真实执行采购模块专属边界测试 P-B01~P-B05
作用：验证采购两张表的约束能正确拦截非法数据，打印每条结果，作为可重复执行的证据。
所有非法插入都被数据库拒绝、不会写入；涉及临时采购单的测试统一在事务内回滚，不污染演示数据。
"""
import pyodbc

# 连接串与项目 db.py 保持一致：本机 SQLEXPRESS + Windows 身份验证
CONN_STR = (
    "DRIVER={ODBC Driver 17 for SQL Server};"
    "SERVER=.\\SQLEXPRESS;DATABASE=ClothingSalesDB;"
    "Trusted_Connection=yes;TrustServerCertificate=yes;Encrypt=no;"
)


def show(label, err):
    """打印被拒绝的结果，只取错误首行避免过长。"""
    msg = str(err).split("\n")[0]
    print(label, "通过：被拒绝 ->", msg)


def main():
    conn = pyodbc.connect(CONN_STR)
    cursor = conn.cursor()

    # 取真实存在的主键值，避免依赖固定编号
    cursor.execute("SELECT TOP 1 sku_id FROM product_sku")
    sku = cursor.fetchone()[0]
    cursor.execute("SELECT TOP 1 employee_id FROM employee")
    emp = cursor.fetchone()[0]
    cursor.execute("SELECT TOP 1 supplier_id FROM supplier")
    sup = cursor.fetchone()[0]
    print("参考值：规格=%s 员工=%s 供应商=%s" % (sku, emp, sup))

    # ---------- 事务内：临时采购单，测 P-B01 数量、P-B04 单价、P-B03 唯一，最后回滚 ----------
    conn.autocommit = False
    try:
        cursor.execute(
            "INSERT INTO purchase_order(supplier_id,employee_id,status)"
            " OUTPUT INSERTED.purchase_order_id VALUES (?,?,?)",
            (sup, emp, "草稿"),
        )
        tmp_po = cursor.fetchone()[0]
        print("已建临时采购单：%s（事务结束后回滚，不留痕）" % tmp_po)

        # P-B01：数量 0，违反 CHECK(quantity>0)；临时单内无此 sku，不会先撞唯一约束
        try:
            cursor.execute(
                "INSERT INTO purchase_item(purchase_order_id,sku_id,quantity,unit_price,subtotal)"
                " VALUES (?,?,?,?,?)",
                (tmp_po, sku, 0, 10.00, 0),
            )
            print("P-B01 失败：数量 0 未被拒绝")
        except pyodbc.Error as e:
            show("P-B01", e)

        # P-B04：负单价，违反 CHECK(unit_price>=0)；上一条失败未写入，不撞唯一
        try:
            cursor.execute(
                "INSERT INTO purchase_item(purchase_order_id,sku_id,quantity,unit_price,subtotal)"
                " VALUES (?,?,?,?,?)",
                (tmp_po, sku, 1, -1.00, -1.00),
            )
            print("P-B04 失败：负单价未被拒绝")
        except pyodbc.Error as e:
            show("P-B04", e)

        # P-B03：先成功插一条正常明细，再插同单同规格重复，违反唯一约束 uq_pi_order_sku
        cursor.execute(
            "INSERT INTO purchase_item(purchase_order_id,sku_id,quantity,unit_price,subtotal)"
            " VALUES (?,?,?,?,?)",
            (tmp_po, sku, 1, 10.00, 10.00),
        )
        try:
            cursor.execute(
                "INSERT INTO purchase_item(purchase_order_id,sku_id,quantity,unit_price,subtotal)"
                " VALUES (?,?,?,?,?)",
                (tmp_po, sku, 2, 10.00, 20.00),
            )
            print("P-B03 失败：重复明细未被拒绝")
        except pyodbc.Error as e:
            show("P-B03", e)
    finally:
        conn.rollback()          # 回滚临时采购单和全部明细
        conn.autocommit = True
        print("事务已回滚，临时数据已清除。")

    # ---------- 独立测试两个外键，用 999999 不存在值，不撞唯一 ----------
    # P-B02：明细引用不存在规格，违反外键 fk_pi_sku（用真实采购单 1）
    try:
        cursor.execute(
            "INSERT INTO purchase_item(purchase_order_id,sku_id,quantity,unit_price,subtotal)"
            " VALUES (?,?,?,?,?)",
            (1, 999999, 1, 10.00, 10.00),
        )
        print("P-B02 失败：不存在规格未被拒绝")
    except pyodbc.Error as e:
        show("P-B02", e)

    # P-B05：采购单引用不存在供应商，违反外键 fk_po_supplier
    try:
        cursor.execute(
            "INSERT INTO purchase_order(supplier_id,employee_id,status) VALUES (?,?,?)",
            (999999, emp, "草稿"),
        )
        print("P-B05 失败：不存在供应商未被拒绝")
    except pyodbc.Error as e:
        show("P-B05", e)

    conn.close()
    print("采购专属边界测试执行完毕，预期 P-B01~P-B05 全部通过。")


if __name__ == "__main__":
    main()
