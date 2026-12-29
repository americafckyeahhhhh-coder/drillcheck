# 在 MoonBit 中使用 Drillcheck

根包 `americafckyeahhhhh-coder/drillcheck` 提供 [公开接口](../pkg.generated.mbti)。下面假设调用项目已将本模块作为依赖引入，或两个模块都在同一个 MoonBit 工作区内。直接试运行无需先发布，见[完整示例](../examples/main.mbt)。

下面是一个可独立执行的黑盒测试。在调用方的 `moon.pkg` 中为测试导入根包。业务代码使用时去掉 `for "test"`。

```text
import {
  "americafckyeahhhhh-coder/drillcheck" @dc,
} for "test"
```

将以下内容保存为 `example_test.mbt`，执行 `moon test`。

```moonbit
test "a two-millimetre sample straddles the contact" {
  let csv =
    #|hole,depth_m,kind,label,from_m,to_m
    #|A,5,rock,sand,2,5
    #|A,5,rock,clay,0,2
    #|A,5,sample,S1,1.999,2.001
  let h = @dc.audit_csv(csv).unwrap()[0]
  let s = h.samples[0]
  assert_eq(s.coverage.clear_mm, 2)
  assert_eq(s.parts.map(p => p.layers[0].line), [3, 2])
}
```

只在输入已知有效的测试中使用 `unwrap()`。对外部输入，请像[可运行示例](../examples/main.mbt)一样分别处理 `Ok(holes)` 和 `Err(errors)`。

## 选择入口

| 函数 | 接受的数据 | 返回内容 |
|---|---|---|
| `metres_to_mm` / `mm_to_metres` | 十进制米数字符串 / 毫米整数 | 合法值返回 `Some`，越界或格式错误返回 `None` |
| `parse_csv` | CSV 文本 | 解析表头、字段和数值，尚未比对各行的关系 |
| `validate` | `Array[Interval]` | 语义错误列表，空数组表示未发现输入错误 |
| `audit` | `Array[Interval]` | 先校验，再按孔分段和归层 |
| `audit_csv` | CSV 文本 | 解析后调用 `audit`，失败时整表拒绝 |

直接构造 `Interval` 时，`line` 为全表唯一正整数，`kind` 取 `Rock` 或 `Sample`。`hole` 和 `label` 不能空白，直接调用时不得带首尾空白。`depth_mm`、`from_mm` 和 `to_mm` 的单位均为毫米。起深可以为零，必须严格小于止深，止深不得超过终孔深度。

CSV 使用英文半角逗号，允许 UTF-8 BOM、CRLF、空行、引号内逗号及换行。双引号用连续两个双引号转义。去掉单元格两端空白后再解析。编号按文本精确匹配，`01` 和 `1` 不同。米数写法如 `0`、`0.1` 或 `120.003`，上限为 `999999.999`，不接受指数、单位、正负号或超过三位小数的值。

## 如何读报告

- `HoleReport.spans` 将零到终孔深度完整切分。每个 `Span` 都有起止深度和原始分层行列表 `layers`。列表长度为零表示缺层，等于一表示唯一分层，大于一表示重叠。
- `HoleReport.samples` 按起深、止深、原始行号升序排列。每件样品只保留与它相交的部分 `parts`。取样自身相互独立，即使两件样品完全重合也分别计算。
- `clear_mm + gap_mm + overlap_mm` 对每个孔等于孔深，对每件样品等于样长。三层或更多层重叠的同一段只计一次。不能将多件样品的长度相加作为全孔覆盖长度。
- 只有取样记录时，全孔标为缺层。只有分层时，`samples` 为空。没有任何数据行时返回 `empty_table`。
- `Problem` 含 `code`、`field`、`line` 和可选的 `other_line`。CSV 行号从 1 开始，带换行的字段指向记录起始行。0 表示与具体行无关。表头或词法错误要先修复，随后才能看到跨行语义错误。
- 可选的 `bridge` 包将结果编码为 JSON。`status` 为 `ok`、`review` 或 `invalid`。只要有一个孔存在缺层或重叠，整份报告就为 `review`。输入失败时 `holes` 为空，`errors` 包含错误。

## 计算方法与资源上限

分层的两端各产生一个事件。逐孔排序并维护当前有效的原始行集合。到达下一深度时先结算左侧区间，再更新集合。同一位置的多个事件之间不生成零长度区间。这样相接的两层不会产生重叠。

对每件样品，二分查找首个止深大于取样起深的分段，再顺序截取到取样止深。因为取样可以相互覆盖，不能假定上一件样品的结束位置就是下一件的遍历起点。

若全表有 N 行，输出中有 K 个分段和来源引用，主要工作是行与事件排序、按行号排序每段的来源，以及查找和输出样品分段。设最大同时覆盖层数为 A，通常散列表操作按均摊常数时间计，复杂度为 O(N log N + K log(A + 2))，存储量为 O(N + K)。计算量与孔深的毫米数无关。

| 限制 | 处理 |
|---|---|
| 库输入超过 4,000,000 个 UTF-16 码元，或浏览器 / 命令行文件超过 4,000,000 字节 | `csv_limit` |
| CSV 单字段超过 512 字节、单记录超过 4096 字节，或解析列数超过 32 | `csv_limit`。有效表头仍必须恰好六列 |
| 分段与来源引用合计超过 `work_limit`，默认 250,000 | `work_limit`，不返回部分报告 |

在 `audit` 或 `audit_csv` 中可以显式传入 `work_limit=...`。全孔和逐样品分段都计入。超限时先检查重复分层，再按整孔分批。随意把同一孔的分层拆进多张表会导致误报缺层。
