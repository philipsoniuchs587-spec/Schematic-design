# Schematic-design

**在 Cadence Virtuoso 中重排原理图、绘制功能符号，并逐端核对重绘前后的连接。**

这个仓库把绘图经验整理成两部分。[Codex Skill](SKILL.md) 帮你规划差分对、偏置、反馈和层次模块的位置。[Cadence SKILL 脚本](scripts/) 用实际引脚坐标放置器件、绘制连线、生成 Symbol，并比较电气记录。两者可以独立使用。

[安装到 Codex](#安装到-codex) · [在 Virtuoso 中试用](#在-virtuoso-中试用) · [重排与核对](#重排与核对) · [生成功能符号](#生成功能符号) · [脚本索引](#脚本索引)

## 从一个容易漏掉的接线错误说起

在 [Bandgap 示例](references/redraw.md) 中，缓冲器的两个输入分别接到不同的网络。

| 端子 | 应接网络 | 核对时可以沿线找到 |
| --- | --- | --- |
| `Ibuf.VINN` | `FILT` | `Rfilt.MINUS`、`Cfilt.PLUS` |
| `Ibuf.VINP` | `VREF` | `Mpout.D`、`Rload.PLUS`、`Ckick.PLUS` |

假如重绘时把这两个输入对调，两根线仍然都有连接，`schCheck` 也可能返回 `(0 0)`。用 [verify.il](scripts/verify.il) 比较这两组端子记录，可以直接看到差异。

```text
MISSING NET Ibuf VINN FILT
MISSING NET Ibuf VINP VREF
EXTRA NET Ibuf VINN VREF
EXTRA NET Ibuf VINP FILT
```

`MISSING` 列出原图中消失的连接，`EXTRA` 列出重绘后多出的连接。这里应先检查 `Ibuf` 的输入极性和反馈线。

同样的方法适用于差分对镜像、折叠共栅 OTA 重排、测试平台整理，以及更换 Symbol 后的父图检查。

## 安装到 Codex

需要 Git 和支持 Skill 的 Codex。下面的命令适用于 PowerShell、Bash 和 Zsh，将仓库放在 [Codex 用户技能目录](https://developers.openai.com/codex/skills/) 下。如果已经安装过同名 Skill，先核对现有版本，保留本地修改。

```sh
git clone https://github.com/philipsoniuchs587-spec/Schematic-design.git "$HOME/.agents/skills/virtuoso-compact-schematic"
```

安装后应能找到 `$HOME/.agents/skills/virtuoso-compact-schematic/SKILL.md`。新技能未出现时可重启 Codex。

**先试一次只读审查。** 在 Codex 中输入下面的请求，并提供可访问的原理图、截图或网表。

> 使用 `$virtuoso-compact-schematic` 审查这张 OTA 原理图。沿信号路径标出差分输入、折叠支路、偏置和补偿网络。列出需要移动的器件、容易接错的端子，以及重排后的核对方法。先给方案，保留原图。

如果只有截图，Codex 可以检查图面并提出排布建议。要读取或修改实际设计，需要在 Virtuoso 中运行脚本，或自行配置可访问该会话的桥接工具。仓库不包含桥接服务、PDK 或示例设计库。

## 在 Virtuoso 中试用

原生脚本面向 Cadence Virtuoso IC6.1.8，可直接从命令解释窗口（CIW）加载，无需安装 Codex。若 Codex 和 Virtuoso 运行在不同机器上，请先将 [scripts](scripts/) 放到 **Virtuoso 所在主机** 可读的目录。

### 先检查脚本能否加载

把下方路径改为实际绝对路径。这两行无需打开原理图，也不会写入设计库。

```lisp
load("/path/to/virtuoso-compact-schematic/scripts/compact.il")
vcsOnGrid(list(1.0 0.5) 0.0625)
```

第二行应返回 `(1.0 0.5)`，表示该点落在指定网格上。这里的 `0.0625` 是示例步长。实际排布前应核对编辑器吸附网格、器件引脚和参数文字所占的空间。

### 测量原理图外框

在原理图编辑器中打开一张非空的 `schematic`，确认当前编辑窗口指向目标视图，再在 CIW 中执行下面的测量命令。

```lisp
vcsSize(geGetEditCellView())
```

函数返回 `(宽 高 面积)`，使用原理图坐标单位。比较前后两版时保持相同的测量范围，并查看参数完整显示时的导出图。部分 CDF 文字可能超出数据库外框。这里的面积只描述原理图占用的画布。

## 重排与核对

**先备份已保存的原图，在独立副本中试排。** 以下示例在同一个 Virtuoso 会话中完成。使用两个不同的视图，检查每次调用的返回值。

1. **记录原图。** 激活原图窗口，加载比较脚本，保存一份独立于视图对象的电气记录。

   ```lisp
   load("/path/to/virtuoso-compact-schematic/scripts/verify.il")
   ref = vcsSnapshot(geGetEditCellView())
   ```

2. **在副本上重排。** 先确定差分对中轴和主信号路径，再安排偏置、补偿、反馈及电源。镜像后重新读取 D/G/S/B 的实际坐标。`vcsPair` 和 `vcsPlace` 适用于未布线实例，移动器件时不会自动拉伸旧导线。参见[差分对函数示例](references/functions.md)与 [BufferOTA 试排](references/buffer.md)。

3. **检查候选图。** 确认当前编辑窗口已切换到重排后的副本，再运行比较。

   ```lisp
   matched = vcsCheckAgainst(geGetEditCellView() ref)
   ```

   两次调用都会执行 `schCheck`，均不自动保存。比较通过时返回匹配的记录数。出现 `MISSING` 或 `EXTRA` 时，先按提示核对端口、器件、属性和端子网络，查明差异后再保存。

4. **保存并回读。** 重新打开候选图，复核电气记录和图面。涉及总线、隐式连接、CDF 回调或自动改名的网络时，还需核对端子集合、有效参数和实际导出的网表。

比较器按名称检查标量网络，要求实例名和网络名稳定。端口顺序、符号极性、标注遮挡和模拟性能需另行验证。

## 生成功能符号

支持运放、通用模块、缓冲器、反相器、与或非系列逻辑门、异或与同或门、D 触发器和二选一多路复用器。完整的 `kind` 参数、极性和引脚顺序见[功能符号规范](references/symbol.md)。

下面用二输入 NAND 演示生成和接线检查。请替换示例库名，并确认以下条件。

- 源库 `ExampleLogicLib` 中已有保存的 `NAND2/schematic`，输入为 `A`、`B`，输出为 `Y`。如有电源端口，示例使用 `VDD` 和 `VSS`。
- 已创建可写的试验库 `SymbolTrial`，目标 `NandPreview/symbol` 和测试单元 `CheckPins01` 尚不存在。

**以下调用会创建并保存试验视图。** 生成器读取源原理图，按照指定类型绘图，遇到已有目标符号会拒绝覆盖。

```lisp
load("/path/to/virtuoso-compact-schematic/scripts/functional_symbol.il")
load("/path/to/virtuoso-compact-schematic/scripts/symbol_wires.il")

vsyGenerate("ExampleLogicLib" "NAND2" "SymbolTrial" "NandPreview"
            "nand" '("A" "B") '("Y"))
```

生成成功后，在试验库中新建父图，检查符号在旋转和镜像后能否正确接线。

```lisp
vtestWires("SymbolTrial" '("NandPreview") "CheckPins01")
```

默认检查 `R0`、`MY`、`MX`、`R90` 四种朝向。若符号有 A、B、Y、VDD、VSS 五个标量端口，预期返回 `(4 20)`，即 4 个实例和 20 个引脚连接。此测试只验证接口与接线。替换正式符号前，还需按端口名迁移原父图的导线，并复核每个受影响的视图。

生成器要求每个端口为单接入点的标量，最多使用一对电源。多位总线、多电源域或带反相横线的端口需要单独处理。

## 脚本索引

| 文件 | 主要入口 | 适用范围 |
| --- | --- | --- |
| [compact.il](scripts/compact.il) | `vcsPin`、`vcsPair`、`vcsLine`、`vcsSize` | 获取引脚位置、镜像排布、绘制正交线段、测量外框 |
| [verify.il](scripts/verify.il) | `vcsSnapshot`、`vcsCheckAgainst` | 记录并比较端口、器件主单元、存储属性和逐端网络 |
| [buffer.il](scripts/buffer.il) | `bufDemo`、`bufAudit` | 针对特定 BufferOTA 拓扑的完整示例，依赖前两个脚本及匹配的源单元 |
| [functional_symbol.il](scripts/functional_symbol.il) | `vsyGenerate` | 从已保存的原理图读取接口，按指定功能生成新符号 |
| [symbol_wires.il](scripts/symbol_wires.il) | `vtestWires` | 在新父图中逐脚接线，保存后重新打开核对 |

## 常见问题

**为什么镜像后看似对称，导线却接不上？**

先用 `vcsPin` 重新读取变换后的端子中心，再检查吸附网格。多个接入点或多个引脚图形需要单独处理。

**为什么改了网名后比较失败？**

`verify.il` 将网名写入记录。对自动改名的内部网络，比较两版中该网络所连接的端子集合，外部接口与显式命名网仍应逐项核对。

**可以直接用 BufferOTA 示例生成自己的电路吗？**

`bufDemo` 会从现有源单元复制实例及参数，脚本中的名称和坐标对应特定拓扑。其他电路可沿用对齐和验证方法，但要按实际器件、引脚与支路重新设计排布。
