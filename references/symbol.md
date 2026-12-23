# Virtuoso 紧凑功能符号

先核实功能和端口，再画外形。用原图、网表、真值表或设计说明确认输入极性、有效电平、时钟边沿和电源域。不能只凭单元名判断，例如模拟 BufferOTA 可能是差分输入运放。使用用户提供的符号作视觉参照，保留目标电路实际接口。

## 选择符号

| `kind` | R0 下的图形 | 输入列表的含义 |
|---|---|---|
| `block` | 普通模块用紧凑矩形和简短功能名，左右独立居中 | 左侧从上到下，输出列表对应右侧。两表均为 `nil` 时按方向、名称自动排列 |
| `opamp` | 右向等腰三角，内侧紧靠输入画 + 和 −，尖端输出 | 前两项依次为真实同相、反相输入。其余偏置从上到下填入左侧空位 |
| `buf` / `inv` | 右向三角，反相器尖端接空心圆 | 单输入、单输出 |
| `and` / `nand` | 左直边，右半圆，NAND 的输出端加空心圆 | 两路或更多输入，输出居中 |
| `or` / `nor` | 输入侧凹弧，两翼收尖，NOR 加输出圆 | 同上 |
| `xor` / `xnor` | OR 轮廓外再加一条同向输入弧，XNOR 加输出圆 | 同上 |
| `dff` / `dffn` | 触发器框，时钟端三角，下降沿在时钟入口加圆 | 数据 D、时钟，单输出 Q |
| `mux2` | 梯形，数据入口标 0 和 1 | 选择为 0 的数据、选择为 1 的数据、选择端，单输出 |

功能明确的电路优先使用约定俗成的图形。比较器要画差分极性并注明比较功能，施密特触发器要画迟滞标记，三态门要有使能端。带异步置复位、反相输出、多电源域、总线或差分输出时用原生绘图接口补齐专用符号。自动矩形只用于初步提取接口，不能充当已知逻辑门或运放的最终符号。

## 版面

- 在 `symbol` 原生 `R0` 朝向，信号从左向右。输入在左，输出在右，VDD 在上，VSS 在下，电源脚沿同一竖轴对齐。只画源视图实际存在的端子。显式区分供电、偏置和普通双向信号。管级原理图里电源端口靠左的习惯只用于 `schematic`。
- 先把单输出和左右端子组的中心定在水平轴上。差分端、成对输入按等距成对排布，奇数路的中间端子对准中轴。多组端子优先按功能分组，再根据父图减少绕线。引出线垂直于连接边，输出圆泡与轮廓、引线都相切。
- 高度取决于最密的一侧和极性、时钟等标记。宽度取决于轮廓、标题、最长引脚名和最短外接线。先缩短多余引线，再收紧主体，必要时只放宽发生冲突的方向。保留可读字号。按真实轮廓和 pin 中心绘制唯一的 `instance/drawing` 选择框。量面积时则用包含标注的完整 OA `bBox`。
- 本机 IC6.1.8 脚本用 `g=0.0625` 的接线网格，端子中心落在整格上。一般模块和多输入门从约 3 格节距开始，五输入 OTA 用 2 格节距，差分对分列中心线上下，电源两端各外伸 2 格。按实际 PDK、字体和父图吸附网格复核。需要更宽网格时同步调整 pin、文字、线段和选择框，不能单独吸附符号的一部分。
- 引脚名用原生 pin name，动态实例名使用 `[@instanceName]`。放入父图确认真实实例名显示完整，检查电源标签、输入极性、反相圆、偏置、反馈线和参数文字。尤其检查用户常用的 90° 旋转和镜像。

## 调用

[functional_symbol.il](../scripts/functional_symbol.il) 是只定义函数的 Cadence SKILL 文件。将它放到 Virtuoso 可读目录并加载。需要已保存的源 schematic 和已建好的目标库。下面以空白试验库 `SymbolTrial` 为例，运行前换成实际可用名称。

```lisp
load("functional_symbol.il")
;; srcLib cell dstLib dstCell kind inputs outputs [title [hi [lo]]]
vsyGenerate("ExampleAnalogLib" "CoreOTA" "SymbolTrial" "CorePreview"
            "opamp" '("VINP" "VINN" "BP" "BC" "BN") '("VO") "CORE")
vsyGenerate("ExampleAnalogLib" "BiasStart" "SymbolTrial" "BiasPreview"
            "block" '("CORE" "FILT") '("GST" "BP" "BC" "BN" "DST") "BIAS")
vsyGenerate("ExampleLogicLib" "NAND2" "SymbolTrial" "NandPreview"
            "nand" '("A" "B") '("Y"))
```

- 参数大小写与源端子严格一致。默认电源名是 `"VDD"`、`"VSS"`。源图缺省的电源不补画。对 `VCC/GND` 或 `vdd!/vss!` 在标题后传入两个真实名字。普通双向端子显式列在左或右，保留原方向。物理排列顺序与网表顺序独立。
- 仅支持单接入点的标量端子和单对电源。遇到未知功能、缺脚、重名、方向冲突、多位总线或不兼容的旧接口会报错。特殊符号要手工保留继承连接、显式属性、反相横线和 CDF 相关信息。模板不会推理晶体管逻辑或自动修改父图。
- 返回新符号的完整外框。若已有目标 `symbol`，函数拒绝覆盖。新建单元且没有旧符号时可用同一源、目标库和 cell。函数库没有 `exit()`，只在独立批处理入口末尾调用 `exit()`。

通过本机 Python bridge 作图时，使用已配置的客户端。以下示例适用于自动上传文件的 SSH 隧道。直连时把脚本放到 Virtuoso 所在机器并传入远端路径。若流程只使用 `client.symbol` 的建图算子，按上表绘制相同轮廓和端口。

```python
from pathlib import Path
from virtuoso_bridge import VirtuosoClient

client = VirtuosoClient.from_env()
root = Path.home() / ".dsh" / "skills" / "virtuoso-ic618-design"
if not (root / "scripts" / "functional_symbol.il").is_file():
    root = Path.home() / ".codex" / "skills" / "virtuoso-compact-schematic"
result = client.load_il(root / "scripts" / "functional_symbol.il")
if not result.ok:
    raise RuntimeError(result.errors)
result = client.execute_skill(
    """vsyGenerate("ExampleLogicLib" "NAND2" "SymbolTrial"
                   "NandPreviewB" "nand" '("A" "B") '("Y"))"""
)
if not result.ok or result.is_nil:
    raise RuntimeError(result.errors)
ports = client.symbol.read_ports("SymbolTrial", "NandPreviewB")
```

## 回读与替换

1. 保存前自动校验实际端口、方向、位宽、信号类型、有效顺序、网格、引线、选择框、反相圆数量、标签间重叠和线条穿字。用 `schSymbolToPinList` 检查 Symbol。独立进程重新打开已保存视图，逐项对照源 schematic 及旧 symbol 的 `schGetPinOrder`、`portOrder`、`termOrder`。查看实际放置后的截图。
2. 在空白测试库用 [symbol_wires.il](../scripts/symbol_wires.il) 放置已生成的示例。示例名必须与库中实际名称一致，测试父图名必须空闲。每脚接独立同方向外部端口，覆盖 R0、MY、MX、R90。此测试只检查接口和可接线性，电路逻辑与模拟指标另验。

```lisp
load("symbol_wires.il")
vtestWires("SymbolTrial" '("CorePreview" "NandPreview") "CheckPins01")
;; Expected for these two examples: 8 instances, 52 connections.
```

3. 要替换正式符号，先备份子单元及所有引用它的父图，记录每个实例的朝向、原 pin 坐标和逐端网络。先在副本中更新符号及父图。用 `dbTransformPoint(centerBox(pin~>fig~>bBox) inst~>transform)` 求各实例新的接线点，按端口名迁移导线和标签。旧生成脚本的固定偏移也要同步更新。按实际改动范围处理顶层、测试平台和其他调用者。
4. 对每个受影响的 **schematic** 执行 `schCheck`，要求 `(0 0)`，保存并独立回读确认所有网络、方向和参数一致。检查导出图，确认可读性与面积改善后再交付。
