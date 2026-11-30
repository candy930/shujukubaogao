# 服装销售管理系统 —— 逻辑结构设计（关系模式 + 3NF 论证）

> 阶段：逻辑结构设计（第 3 周里程碑：逻辑设计定稿）
> 硬性要求：所有关系模式达到 3NF，文档写明函数依赖与判定过程。

---

## 一、E-R 图向关系模式的转换（应用指导书附件4转换原则）

| 转换规则 | 应用 |
|---|---|
| 一个实体 → 一个关系模式，属性=实体属性，键=实体码 | 11 个业务实体 → 11 个业务关系模式，另加 1 张审计表 audit_log，共 12 张 |
| 1:n 联系 → 与 n 端合并，1 端码作为外键加入 n 端 | 分类-商品、商品-规格、供应商-采购单、员工-采购单、员工-销售单、会员-销售单、规格-流水 |
| m:n 联系 → 独立关系模式，键=各实体键组合 | 采购单-SKU（→采购明细）、销售单-SKU（→销售明细） |

---

## 二、关系模式定义（下划线为主键，FK 标注外键）

```
1. 员工     employee(<u>employee_id</u>, name, login_name, password, role, phone, status)
2. 分类     category(<u>category_id</u>, category_name, parent_id FK, season)
3. 供应商   supplier(<u>supplier_id</u>, supplier_name, contact, phone, address, status)
4. 会员     member(<u>member_id</u>, member_name, phone, points, level, reg_date)
5. 商品     product(<u>product_id</u>, style_code, product_name, brand, category_id FK, standard_price, description)
6. 商品规格 product_sku(<u>sku_id</u>, product_id FK, color, size, purchase_price, sale_price, stock_qty, safe_stock)
7. 采购单   purchase_order(<u>purchase_order_id</u>, supplier_id FK, employee_id FK, op_date, total_amount, status)
8. 采购明细 purchase_item(<u>item_id</u>, purchase_order_id FK, sku_id FK, quantity, unit_price, subtotal)
9. 销售单   sale_order(<u>sale_order_id</u>, member_id FK, employee_id FK, op_date, total_amount, discount, paid_amount, status)
10. 销售明细 sale_item(<u>item_id</u>, sale_order_id FK, sku_id FK, quantity, unit_price, subtotal)
11. 库存流水 stock_io(<u>io_id</u>, sku_id FK, io_type, quantity, ref_no, employee_id FK, io_time)
12. 审计日志 audit_log(<u>log_id</u>, table_name, operation, record_id, detail, op_time)
```

> 表数量口径：全库物理表共 12 张 = 11 张业务表（模式 1~11）+ 1 张审计表（模式 12，audit_log）。审计表在物理与对象阶段创建，只追加、不修改删除，由负责安全运维的组员 4 主笔。

---

## 三、函数依赖与 3NF 判定（逐表）

> 判定方法：先确定候选键（码），再判断非主属性是否完全函数依赖于码（2NF），是否存在非主属性对码的传递函数依赖（3NF）。

### 3.1 employee
- 函数依赖：`employee_id → {name, login_name, password, role, phone, status}`；`login_name → employee_id`（login_name 唯一）
- 候选键：`employee_id`（主键）、`login_name`（唯一键）
- 主属性间无部分依赖；非主属性完全函数依赖主键；无传递依赖 → **满足 3NF** ✅

### 3.2 category
- 函数依赖：`category_id → {category_name, parent_id, season}`
- 主键单属性，无部分依赖、无传递依赖 → **满足 3NF** ✅

### 3.3 supplier
- 函数依赖：`supplier_id → {supplier_name, contact, phone, address, status}`
- 主键单属性 → **满足 3NF** ✅

### 3.4 member
- 函数依赖：`member_id → {member_name, phone, points, level, reg_date}`
- 主键单属性 → **满足 3NF** ✅

### 3.5 product
- 函数依赖：`product_id → {style_code, product_name, brand, category_id, standard_price, description}`；`style_code → product_id`（款号唯一）
- 候选键：`product_id`、`style_code`
- category_id 是外键，但不存在 `product_id → category_id → ...` 的传递依赖（传递依赖指非主属性决定非主属性，外键引用不构成传递依赖）→ **满足 3NF** ✅

### 3.6 product_sku
- 函数依赖：`sku_id → {product_id, color, size, purchase_price, sale_price, stock_qty, safe_stock}`；`(product_id, color, size) → sku_id`
- 候选键：`sku_id`（主键）、`(product_id, color, size)`（唯一键）
- 非主属性完全函数依赖主键，无传递依赖 → **满足 3NF** ✅

### 3.7 purchase_order
- 函数依赖：`purchase_order_id → {supplier_id, employee_id, op_date, total_amount, status}`
- total_amount 由明细求和派生（见 3.12 冗余说明）
- 主键单属性 → **满足 3NF** ✅

### 3.8 purchase_item
- 函数依赖：`item_id → {purchase_order_id, sku_id, quantity, unit_price, subtotal}`；`(purchase_order_id, sku_id) → quantity, unit_price, subtotal`
- 候选键：`item_id`、`(purchase_order_id, sku_id)`
- **subtotal = quantity × unit_price**，存在 `item_id → (quantity, unit_price) → subtotal` 的传递依赖，**理论上不满足 3NF** ⚠️
- **处理：保留 subtotal 作为可控冗余**（见 3.12），其余属性满足 3NF ✅

### 3.9 sale_order
- 函数依赖：`sale_order_id → {member_id, employee_id, op_date, total_amount, discount, paid_amount, status}`
- total_amount、paid_amount 派生（冗余，见 3.12）
- 主键单属性 → **满足 3NF** ✅

### 3.10 sale_item
- 函数依赖：同 purchase_item，`item_id → (quantity, unit_price) → subtotal` 存在传递依赖 ⚠️
- 保留 subtotal 冗余，其余满足 3NF ✅

### 3.11 stock_io
- 函数依赖：`io_id → {sku_id, io_type, quantity, ref_no, employee_id, io_time}`
- 主键单属性 → **满足 3NF** ✅

### 3.12 audit_log
- 函数依赖：`log_id → {table_name, operation, record_id, detail, op_time}`
- 主键单属性自增，无部分依赖；表名、操作类型、记录号、详情、时间都是对一条审计记录的独立描述，互相无决定关系，无传递依赖 → **满足 3NF** ✅
- 审计表只追加、不修改删除，不含任何派生属性，是操作追责的权威依据。

---

## 四、可控冗余说明（老师 PPT 明确要求）

| 冗余属性 | 理论问题 | 保留理由 |
|---|---|---|
| purchase_item.subtotal | 传递函数依赖，非 3NF | 明细行频繁查询，避免每次查询重复计算 quantity×unit_price，提高性能 |
| sale_item.subtotal | 同上 | 同上 |
| sale_order.total_amount | 可由明细求和导出 | 销售单列表高频展示总金额，联表求和成本高 |
| sale_order.paid_amount | 可由 total_amount×discount 导出 | 同上，且折扣规则复杂，落库保证口径一致 |

> 结论：除上述**明确注明理由的可控冗余**外，所有关系模式达到 3NF，满足"3NF 是底线"的硬性要求。

---

## 五、三类完整性约束

### 5.1 实体完整性
- 所有主键 NOT NULL + PRIMARY KEY（自增）。

### 5.2 参照完整性（外键 + 级联策略，慎用 CASCADE，优先 NO ACTION）
| 外键 | 引用 | ON DELETE | ON UPDATE |
|---|---|---|---|
| product.category_id | category.category_id | NO ACTION | CASCADE |
| product_sku.product_id | product.product_id | NO ACTION | CASCADE |
| purchase_order.supplier_id | supplier.supplier_id | NO ACTION | CASCADE |
| purchase_order.employee_id | employee.employee_id | NO ACTION | CASCADE |
| purchase_item.purchase_order_id | purchase_order.purchase_order_id | CASCADE | CASCADE |
| purchase_item.sku_id | product_sku.sku_id | NO ACTION | CASCADE |
| sale_order.member_id | member.member_id | NO ACTION | CASCADE |
| sale_order.employee_id | employee.employee_id | NO ACTION | CASCADE |
| sale_item.sale_order_id | sale_order.sale_order_id | CASCADE | CASCADE |
| sale_item.sku_id | product_sku.sku_id | NO ACTION | CASCADE |
| stock_io.sku_id | product_sku.sku_id | NO ACTION | CASCADE |

> 设计说明：明细随主单删除用 CASCADE（主单取消则明细一起删）；基础数据（商品/供应商/会员）被业务引用时禁止删除，用 NO ACTION 保护数据一致性。

### 5.3 用户自定义完整性（CHECK / DEFAULT / UNIQUE）
| 约束 | 表.列 | 规则 |
|---|---|---|
| CHECK | product_sku.stock_qty | ≥ 0 |
| CHECK | product_sku.safe_stock | ≥ 0 |
| CHECK | purchase_item.quantity | > 0 |
| CHECK | sale_item.quantity | > 0 |
| CHECK | sale_order.discount | 0 ≤ discount ≤ 1 |
| CHECK | member.points | ≥ 0 |
| DEFAULT | sale_order.status | '草稿' |
| DEFAULT | member.points | 0 |
| UNIQUE | employee.login_name | 登录名唯一 |
| UNIQUE | product.style_code | 款号唯一 |
| UNIQUE | product_sku(product_id, color, size) | 同款同色同码唯一 |

---

## 六、外模式设计（视图）

| 视图 | 用途 | 对应成员 |
|---|---|---|
| v_purchase_detail 采购明细视图 | 联表显示采购单+商品+规格+供应商 | 组员1（杨金橘） |
| v_sale_detail 销售明细视图 | 联表显示销售单+商品+规格+会员，简化查询、逻辑隔离 | 组员2（岑雨涵） |
| v_stock 库存查询视图 | 联表显示规格+商品+分类的实时库存 | 组员3（郑欣宜） |
| v_low_stock 低库存预警视图 | 列出低于安全库存的 SKU | 组员3（郑欣宜） |
| v_sales_report 销售统计视图 | 按日/商品聚合销售额与销量 | 组员4（张琪） |

---

## 七、里程碑结论

12 张表（11 业务 + 1 审计）中，核心表均达到 3NF；4 处可控冗余已注明理由；实体/参照/用户自定义三类完整性约束齐备；外模式（5 个视图）设计完成。逻辑设计定稿，进入物理结构设计（建库建表 + 约束 + 索引）。
