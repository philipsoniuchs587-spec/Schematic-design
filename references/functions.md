# SKILL 函数示例

以下用法适用于已在临时视图中放置、已设置参数且还未连线的器件。脚本不处理原有导线拉伸。将脚本放在 Virtuoso 可读目录，按实际路径加载。

```lisp
load("compact.il")
load("verify.il")
;; ma, mb and tail are unwired instance IDs, cv is the working schematic.
g=0.0625
pins='("D" "S")
halfPitch=vcsPair(ma mb pins 0.0:2.625 0.50 g)
vcsPlace(tail pins 0.0:1.625 "R0" g)
leftS=vcsPin(ma "S")
rightS=vcsPin(mb "S")
joinY=2.125
vcsLine(cv leftS list(car(leftS) joinY) g)
vcsLine(cv rightS list(car(rightS) joinY) g)
vcsLine(cv list(car(leftS) joinY) list(car(rightS) joinY) g)
vcsLine(cv list(0.0 joinY) vcsPin(tail "D") g)
```

坐标示例取自 smic18ee 的 NMOS 对。换 PDK 时按端子和文字重新计算 `g`、净空、行高与 `joinY`。D、S 应同列且方向正确。换为 PMOS 输入时，尾管通常在输入对上方，共源线随之上移。体端以网表为准。所有距离均为原理图用户单位。

| 函数 | 用途 |
|---|---|
| `vcsPin(i "G")`、`vcsAnchor(i pins)` | 从 master 的 pin 图形取中心并施加实例变换。锚点取一个端子或两个端子的中点。多接入点需先选定实际图形。 |
| `vcsPlace(i pins target orient g)` | 先设朝向，再按目标锚点平移，核对变换后的端子是否上格。 |
| `vcsPitch(i a j b gap g 'x)` | 给定两个定向实例和对应锚点，向上取整求左右节距。用 `'y` 时按下、上顺序传入。多行多列取相交物件所需节距的最大值。 |
| `vcsPair(i j pins center gap g)` | 对称放置，返回实际半距。默认 `R0/MY`，可在末尾传 `"MY" "R0"`。净空 `gap` 需含实例框以外的文字和走线空间。 |
| `vcsLine(cv a b g "BIAS" at "lowerRight")` | 建单段正交细线，拒绝斜线、零长线和锚点越界。可省略网名及后续参数。 |
| `vcsMirror(i j xc)`、`vcsSpace(cv gap)` | 核对同名端子的镜像和实例框间距。线与文字冲突另看带参数的导出。 |
| `vcsSize(cv)` | 返回 OA 视图外框的宽、高、面积。显示内容超框时应单独复核。 |

## 在重排前后比对电气记录

先在未改动的源图上捕获基线。对副本完成排布和接线后再比较。两个函数都会重新提取连通性，遇到 `schCheck` 异常或不匹配会报错。它们不执行保存。

```lisp
load("verify.il")
ref=vcsSnapshot(oldCv)
;; Reposition and rewire the candidate here. Keep ref unchanged.
matched=vcsCheckAgainst(newCv ref)
```

若同一视图原位编辑，基线必须在修改前取得。独立进程回读时，从备份重新生成基线，再查已保存图。`vcsCompare(oldCv newCv)` 保留原有用法，适用于已完成提取的两个独立对象。捕获报错后必须检查返回值，失配时不得继续写回。

比较器核对器件主单元、存储属性、端口及每个器件端子的网名，返回相符条目数。它要求实例名和网络名稳定，按标量端子处理，跳过 basic 的端口图元。自动改名的内部网需按端子集合比较。对总线、隐式连接或依赖 CDF 回调的设计，另核对实际导出的网表及有效参数。图形、注释、端口顺序和符号极性单独验收。
