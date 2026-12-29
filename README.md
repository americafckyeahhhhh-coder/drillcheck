# Drillcheck · 钻孔区间质检

[![Build and test](https://github.com/americafckyeahhhhh-coder/drillcheck/actions/workflows/ci.yml/badge.svg)](https://github.com/americafckyeahhhhh-coder/drillcheck/actions/workflows/ci.yml)　[MIT](LICENSE)　[两孔算例](examples/README.md)　[接口与边界](docs/api.md)

Drillcheck 用 MoonBit 将钻孔分层记录与取样区间对照，指出哪些位置没有分层、哪些位置有多条分层，并保留每段对应的原始行号。

举例说，一件样品从 6 米取到 9 米。直接把相交的岩层长度相加会得到 **3.300 米**，比样长还多。查看[编录表](examples/field.csv)可以发现，砂岩与泥岩在 6.500 至 7.000 米重复覆盖，8.000 至 8.200 米则没有任何分层记录。

![模拟样品 ZK01 / S02 的五段归层和原始行号](docs/field.svg)

三米样长中，**2.300 米有唯一分层，0.200 米缺层，0.500 米有歧义**。重复覆盖只计一次。多层重叠与缺层有时会在总长中相互抵消，所以即使累计长度刚好等于样长，仍需逐段检查。

## 直接试用

从 [GitHub Releases](https://github.com/americafckyeahhhhh-coder/drillcheck/releases/latest) 下载 `drillcheck.html`，保存后用现代浏览器打开。页面不需要服务器，文件只在本机处理。

1. 打开后默认显示模拟孔 ZK01 的样品 S02。点重叠段的 `#3` 或 `#4` 可跳到原始行。
2. 点「查看与编辑」，将第 3 行的止深改为 `6.5`，第 5 行的起深改为 `8`，然后点「应用并校验」。两处异常都应消失。这里只是演示，真实编录必须有原始依据才能修改。
3. 切换到 ZK02，选择样品 S01。它恰好从两层交界的 2 米开始，1.250 米全在细砂中。
4. 导入自己的 UTF-8 CSV，或粘贴到编辑器。页面显示当前选区，导出 JSON 包含**全部钻孔**，不会改写原始 CSV。

## 从源码运行

先[安装 MoonBit](https://www.moonbitlang.com/download/)。在仓库根目录执行下列命令。纯 MoonBit 示例不依赖 Node.js。

```sh
git clone https://github.com/americafckyeahhhhh-coder/drillcheck.git
cd drillcheck
moon update
moon run examples
moon test
```

[示例程序](examples/main.mbt)会列出 ZK01 的分段明细。S02 的汇总行应为 `clear=2300 gap=200 overlap=500 mm`。

### 本地文件与离线页面

以下步骤使用 Node.js 24，无需 `npm install`。先编译 [MoonBit 导出层](bridge/analyze.mbt)，再选择读取 CSV 或生成单文件页面。

```sh
moon build --target js --release
node scripts/check.mjs examples/clean.csv
node scripts/build-demo.mjs
```

生成文件位于 `_build/demo/index.html`。重新构建离线页面时，需要保留 MoonBit 标准库和依赖目录内的许可证。自定义工具链路径可设环境变量 `MOON_HOME`。

命令 `node scripts/check.mjs FILE.csv` 向标准输出写入一份 JSON，用 `-` 作为路径时读取标准输入。

| 文件 | 退出码 | status | 预期结果 |
|---|---:|---|---|
| [clean.csv](examples/clean.csv) | 0 | ok | 两毫米样品跨层，两侧各一毫米 |
| [field.csv](examples/field.csv) | 1 | review | 有缺层或重叠，输出完整报告 |
| [invalid.csv](examples/invalid.csv) | 2 | invalid | 重复样号和超深，只有错误清单 |

## 输入约定

```csv
孔号,终孔深度,类别,名称,起深,止深
甲,5,分层,砂岩,2,5
甲,5,分层,泥岩,0,2
甲,5,取样,"样,01",1.999,2.001
```

- 支持中英文六列表头，可调换列序。英文为 `hole,depth_m,kind,label,from_m,to_m`。类别为 `rock` / `sample` 或「分层」/「取样」。
- 深度沿钻孔方向，以米输入，最多三位小数。内部使用整数毫米，区间含起点、不含终点。每孔只有一个终孔深度。
- 同孔取样编号必须唯一。不同取样可以相交，岩性名可以重复。相同岩性名的两条重叠记录仍会标为重叠。
- [MoonBit 接口文档](docs/api.md)说明如何从数组或 CSV 调用、如何处理无分层记录的孔，以及如何识别导入失败和计算上限。

## 验证与适用范围

[持续集成](.github/workflows/ci.yml)检查格式和公开接口，执行构建、示例、MoonBit 测试、Node 文件测试及离线打包。主要验证环境为 MoonBit `v1.0.0-rc3+59b6157b9`、Node.js 24。Linux 运行 Wasm GC、Wasm、JS 和 Native 测试。

[小范围穷举](oracle_test.mbt)遍历四毫米内的 1,000 种有序三层组合，每种检查 10 个取样窗口。[跨语言测试](scripts/oracle.test.mjs)将 500 份乱序双孔 CSV 的实际 JSON 结果与逐毫米参考计算比较。

本工具只检查沿孔深度上的关系。没有分层记录表示资料缺失，无法据此推断地层或岩芯是否存在。它不校正倾角、不计算真厚度、不判定岩性，也不用于直接作出工程决策。所有示例均为模拟数据。

## 来源与许可

- 本项目采用 [MIT](LICENSE)。代码、测试、演示和说明使用 OpenAI Codex 生成及迭代，测试结果可按上述步骤复核。
- [JuliaEarth/DrillHoles.jl](https://github.com/JuliaEarth/DrillHoles.jl)（[MIT](https://github.com/JuliaEarth/DrillHoles.jl/blob/master/LICENSE)）提供了按孔号关联分层与样品表的领域参考。本项目独立实现分段与校验，没有移植其源代码或采用其数据。
- CSV 解析依赖 [moonbitstack/mooncsv](https://github.com/moonbitstack/mooncsv) 0.4.0，其依赖为 [moonvar](https://github.com/moonbitstack/moonvar) 0.6.0 和 [moonknob](https://github.com/moonbitstack/moonknob) 0.5.0。三者采用 Apache-2.0。[MoonBit core](https://github.com/moonbitlang/core) 采用 Apache-2.0。构建脚本会把实际使用版本的许可与标准库声明嵌入离线文件。
