# 服装销售管理系统 —— 概念结构设计（E-R 图）

> 阶段：概念结构设计（第 2 周里程碑：概念设计定稿）
> 设计方法：自底向上 —— 先按模块画局部 E-R 图，再合并为全局 E-R 图，消解三类冲突、消除冗余。
> 图可直接用 draw.io / Visio 照 Mermaid 代码绘制，或复制到支持 Mermaid 的工具自动渲染。

---

## 一、实体与联系识别（依据 DFD 与数据字典）

### 1.1 实体清单（11 个）

| 实体 | 说明 | 主键 |
|---|---|---|
| 员工 employee | 系统操作人员 | employee_id |
| 商品分类 category | 品类 | category_id |
| 供应商 supplier | 供货方 | supplier_id |
| 会员 member | 顾客 | member_id |
| 商品 product | 服装款式 | product_id |
| 商品规格 product_sku | 颜色×尺码组合（弱实体，依赖商品） | sku_id |
| 采购单 purchase_order | 采购主单 | purchase_order_id |
| 采购明细 purchase_item | 采购行项（联系实体） | item_id |
| 销售单 sale_order | 销售主单 | sale_order_id |
| 销售明细 sale_item | 销售行项（联系实体） | item_id |
| 库存流水 stock_io | 出入库留痕 | io_id |

### 1.2 联系清单与基数

| 联系 | 参与实体 | 基数 | 说明 |
|---|---|---|---|
| 包含 | 分类 → 商品 | 1 : n | 一个分类包含多个商品 |
| 拥有 | 商品 → 规格(SKU) | 1 : n | 一个商品有多个颜色×尺码规格 |
| 供货 | 供应商 → 采购单 | 1 : n | 一个供应商对应多张采购单 |
| 经办采购 | 员工 → 采购单 | 1 : n | 一个采购员经办多张采购单 |
| 采购包含 | 采购单 → 采购明细 → SKU | 1 : n : 1 | 采购单与 SKU 间为 m:n，通过明细连接 |
| 下单 | 会员 → 销售单 | 1 : n | 一个会员可有多张销售单 |
| 经办销售 | 员工 → 销售单 | 1 : n | 一个销售员经办多张销售单 |
| 销售包含 | 销售单 → 销售明细 → SKU | 1 : n : 1 | 销售单与 SKU 间为 m:n，通过明细连接 |
| 记录 | SKU → 库存流水 | 1 : n | 一个规格有多条出入库流水 |

---

## 二、局部 E-R 图（按模块，每人一张）

### 2.1 基础数据模块（组长）

```mermaid
erDiagram
    CATEGORY ||--o{ PRODUCT : "包含 1:n"
    PRODUCT ||--o{ PRODUCT_SKU : "拥有 1:n"

    CATEGORY {
        int category_id PK
        varchar category_name
        int parent_id FK
        varchar season
    }
    PRODUCT {
        int product_id PK
        varchar style_code
        varchar product_name
        varchar brand
        int category_id FK
        decimal standard_price
        varchar description
    }
    PRODUCT_SKU {
        int sku_id PK
        int product_id FK
        varchar color
        varchar size
        decimal purchase_price
        decimal sale_price
        int stock_qty
        int safe_stock
    }
```

### 2.2 采购管理模块（组员1）

```mermaid
erDiagram
    SUPPLIER ||--o{ PURCHASE_ORDER : "供货 1:n"
    EMPLOYEE ||--o{ PURCHASE_ORDER : "经办 1:n"
    PURCHASE_ORDER ||--o{ PURCHASE_ITEM : "包含 1:n"
    PRODUCT_SKU ||--o{ PURCHASE_ITEM : "对应 1:n"

    SUPPLIER {
        int supplier_id PK
        varchar supplier_name
        varchar contact
        varchar phone
        varchar address
        varchar status
    }
    EMPLOYEE {
        int employee_id PK
        varchar name
        varchar login_name
        varchar password
        varchar role
        varchar phone
        varchar status
    }
    PURCHASE_ORDER {
        int purchase_order_id PK
        int supplier_id FK
        int employee_id FK
        datetime op_date
        decimal total_amount
        varchar status
    }
    PURCHASE_ITEM {
        int item_id PK
        int purchase_order_id FK
        int sku_id FK
        int quantity
        decimal unit_price
        decimal subtotal
    }
    PRODUCT_SKU {
        int sku_id PK
        int product_id FK
        varchar color
        varchar size
    }
```

### 2.3 销售管理模块（组员2）

```mermaid
erDiagram
    MEMBER ||--o{ SALE_ORDER : "下单 1:n"
    EMPLOYEE ||--o{ SALE_ORDER : "经办 1:n"
    SALE_ORDER ||--o{ SALE_ITEM : "包含 1:n"
    PRODUCT_SKU ||--o{ SALE_ITEM : "对应 1:n"

    MEMBER {
        int member_id PK
        varchar member_name
        varchar phone
        int points
        varchar level
        date reg_date
    }
    EMPLOYEE {
        int employee_id PK
        varchar name
        varchar role
    }
    SALE_ORDER {
        int sale_order_id PK
        int member_id FK
        int employee_id FK
        datetime op_date
        decimal total_amount
        decimal discount
        decimal paid_amount
        varchar status
    }
    SALE_ITEM {
        int item_id PK
        int sale_order_id FK
        int sku_id FK
        int quantity
        decimal unit_price
        decimal subtotal
    }
    PRODUCT_SKU {
        int sku_id PK
        int product_id FK
        varchar color
        varchar size
    }
```

### 2.4 库存管理模块（组员3）

```mermaid
erDiagram
    PRODUCT_SKU ||--o{ STOCK_IO : "记录 1:n"
    PRODUCT ||--o{ PRODUCT_SKU : "拥有 1:n"

    PRODUCT {
        int product_id PK
        varchar style_code
        varchar product_name
    }
    PRODUCT_SKU {
        int sku_id PK
        int product_id FK
        varchar color
        varchar size
        int stock_qty
        int safe_stock
    }
    STOCK_IO {
        int io_id PK
        int sku_id FK
        varchar io_type
        int quantity
        varchar ref_no
        int employee_id FK
        datetime io_time
    }
```

### 2.5 统计与安全模块（组员4）

```mermaid
erDiagram
    EMPLOYEE ||--o{ SALE_ORDER : "经办 1:n"
    SALE_ORDER ||--o{ SALE_ITEM : "包含 1:n"
    PRODUCT_SKU ||--o{ SALE_ITEM : "对应 1:n"

    EMPLOYEE {
        int employee_id PK
        varchar name
        varchar role
    }
    SALE_ORDER {
        int sale_order_id PK
        int employee_id FK
        datetime op_date
        decimal total_amount
    }
    SALE_ITEM {
        int item_id PK
        int sale_order_id FK
        int sku_id FK
        int quantity
        decimal subtotal
    }
    PRODUCT_SKU {
        int sku_id PK
        varchar color
        varchar size
    }
```

---

## 三、全局 E-R 图（合并结果）

```mermaid
erDiagram
    CATEGORY ||--o{ PRODUCT : "包含 1:n"
    PRODUCT ||--o{ PRODUCT_SKU : "拥有 1:n"
    SUPPLIER ||--o{ PURCHASE_ORDER : "供货 1:n"
    EMPLOYEE ||--o{ PURCHASE_ORDER : "经办采购 1:n"
    EMPLOYEE ||--o{ SALE_ORDER : "经办销售 1:n"
    MEMBER ||--o{ SALE_ORDER : "下单 1:n"
    PURCHASE_ORDER ||--o{ PURCHASE_ITEM : "采购包含 1:n"
    PRODUCT_SKU ||--o{ PURCHASE_ITEM : "对应 1:n"
    SALE_ORDER ||--o{ SALE_ITEM : "销售包含 1:n"
    PRODUCT_SKU ||--o{ SALE_ITEM : "对应 1:n"
    PRODUCT_SKU ||--o{ STOCK_IO : "记录 1:n"

    EMPLOYEE {
        int employee_id PK
        varchar name
        varchar login_name UK
        varchar password
        varchar role
        varchar phone
        varchar status
    }
    CATEGORY {
        int category_id PK
        varchar category_name
        int parent_id FK
        varchar season
    }
    SUPPLIER {
        int supplier_id PK
        varchar supplier_name
        varchar contact
        varchar phone
        varchar address
        varchar status
    }
    MEMBER {
        int member_id PK
        varchar member_name
        varchar phone
        int points
        varchar level
        date reg_date
    }
    PRODUCT {
        int product_id PK
        varchar style_code UK
        varchar product_name
        varchar brand
        int category_id FK
        decimal standard_price
        varchar description
    }
    PRODUCT_SKU {
        int sku_id PK
        int product_id FK
        varchar color
        varchar size
        decimal purchase_price
        decimal sale_price
        int stock_qty
        int safe_stock
    }
    PURCHASE_ORDER {
        int purchase_order_id PK
        int supplier_id FK
        int employee_id FK
        datetime op_date
        decimal total_amount
        varchar status
    }
    PURCHASE_ITEM {
        int item_id PK
        int purchase_order_id FK
        int sku_id FK
        int quantity
        decimal unit_price
        decimal subtotal
    }
    SALE_ORDER {
        int sale_order_id PK
        int member_id FK
        int employee_id FK
        datetime op_date
        decimal total_amount
        decimal discount
        decimal paid_amount
        varchar status
    }
    SALE_ITEM {
        int item_id PK
        int sale_order_id FK
        int sku_id FK
        int quantity
        decimal unit_price
        decimal subtotal
    }
    STOCK_IO {
        int io_id PK
        int sku_id FK
        varchar io_type
        int quantity
        varchar ref_no
        int employee_id FK
        datetime io_time
    }
```

---

## 四、合并过程中的冲突消解（答辩必考）

局部 E-R 图合并为全局 E-R 图时，解决了三类冲突：

### 4.1 命名冲突（同名异义 / 异名同义）
| 冲突 | 表现 | 消解方案 |
|---|---|---|
| 异名同义 | 组员1称「商品规格」，组员2称「SKU」 | 统一命名为「商品规格 product_sku」 |
| 异名同义 | 组员2称「销售单」，组员4称「订单」 | 统一命名为「销售单 sale_order」 |

### 4.2 属性冲突（属性域冲突 / 取值单位冲突）
| 冲突 | 表现 | 消解方案 |
|---|---|---|
| 属性域冲突 | 采购模块「价格」用进价，销售模块「价格」用售价 | 区分两个属性：purchase_price（进价）、sale_price（售价），不混用 |
| 取值单位冲突 | 金额一处写「元」，一处写「分」 | 统一单位为「元」，DECIMAL(10,2) |

### 4.3 结构冲突
| 冲突 | 表现 | 消解方案 |
|---|---|---|
| 同一对象抽象不同 | 组员3把「库存量」当作商品属性，组长当作规格属性 | 统一为 SKU 属性（因库存按颜色×尺码粒度管理），商品不设库存量 |
| 联系类型不同 | 采购模块「供应商-采购单」有人标 1:1，有人标 1:n | 按业务语义定 1:n（一个供应商可多次供货） |

### 4.4 冗余消除
- 「销售单.总金额」本可由明细小计求和导出，但为高频查询性能，**保留冗余并注明理由**（老师 PPT：范式不是越高越好，为性能可控冗余须写明理由）。
- 「采购明细.小计」「销售明细.小计」= 数量×单价，为简化查询保留，理由同上。

---

## 五、里程碑结论

11 个实体、9 组联系（含 2 个 m:n 联系通过明细实体化解）已通过小组评审，冲突消解完毕，概念设计定稿，进入逻辑结构设计（E-R 转关系模式 + 3NF 论证）。
