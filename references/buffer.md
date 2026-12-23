# BufferOTA 试排

这是 smic18ee 下的一个具体拓扑。示例脚本 [buffer.il](../scripts/buffer.il) 从源 schematic 复制既有实例及参数，在另一个库的新单元内重新排布。加载脚本本身不会创建视图。

## 图如何组织

- 中心线穿过 Mtn 的 D/S 与 Ma、Mb 共源线的中点。Ma、Mb 的栅朝外，VINP 和 VINN 各贴对应栅。上方两条折叠线等高，FL 和 FR 分别进左右支路。
- 左右由上至下各有四层，分别为 Mpa/Mpb、Mfa/Mfb、Mdi/Mdr、Mnma/Mnmb。相同功能的两管共享行坐标。顶部 BP、底部 PDI 的公共栅线朝内。PDI 横线与 Mtn 接地竖线内部交叉，无接点。
- 左外列把 Cff 填在偏置支路下方，FL 短线朝右，与上方 VSS 保持间隔。右外列用 Mup 与 Mshift 下方的空间容纳 Cm 和 Rz，PG 通过 T 接点直达 Mshift 栅与 Cm，串联节点 NC 清楚可见。
- 保留 Mshift 的 S、B 同接 VO，Mpcb 的 D、G 同接 PC。补偿链为 PG → Cm → NC → Rz → VINP。Cff 只接 FL 和 VSS。

## 在临时库中复用

先确认本机存在对应的源单元、smic18ee 以及独立的可写试验库。下面的目标库名和单元名为示例。运行在独立的 Virtuoso 批处理进程中，便于失败时释放临时视图。已有目标单元会被拒绝。

```lisp
load("compact.il")
load("verify.il")
load("buffer.il")
bufDemo("ExampleAnalogLib" "CompactTrial" "BufferOTA_compact")
```

例中每格为 0.0625。输入对的半距由 `vcsPair` 按两侧实例框及 8 格共用体端标注空间求得，此处为 13 格。折叠支路和外侧列距中轴分别 42、72 格，可用第 4、5 个实参增大。主要纵向通道和引脚偏移专用于本例，其他拓扑需重新设计。

示例在新视图里默认只生成电路与电气标识，源图的独立说明留在原处，日志以 `SOURCE NOTE` 列出未复制的文字。先检查图面，再决定是否补注。第 6 个参数可显式列出需复制的文字和落点，每项为源图中的唯一完整原文及横、纵网格序号。文字必须完全匹配，程序不会自动避让。

```lisp
bufDemo("ExampleAnalogLib" "CompactTrial" "BufferOTA_note" 42 72
        '(("05    LEVEL SHIFT     /     RC" 42 88)))
```

重新打开已保存的试排视图后运行 `bufAudit(cv)` 检查五对管和中轴，再按[函数示例](functions.md)独立核对电气连接。用 `hiExportImage` 的 `?exportRegion 'entireDesign` 导出。本机试验中无标题版外框为 12.4875 × 5.475，补一行标题后为 12.4875 × 5.775。两版各有 262 条电气记录与源图一致。
