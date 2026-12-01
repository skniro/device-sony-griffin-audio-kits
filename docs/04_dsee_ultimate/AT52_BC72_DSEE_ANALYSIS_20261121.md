# Xperia 1 II / 1 III DSEE Ultimate 可行性复核

- 日期：2026-11-21
- 范围：只读分析。未修改设备，未修改任何镜像/刷机包，未生成可刷模块。
- 结论：**不可行（OEM 组件替换路线）**。DSEE Ultimate 的缺失部分是 J9110 msmnile
  audio HAL 内的 32-bit 数据通路和 `dsee_ultimate_supported` 状态机；AT52/BC72 的
  kona/lahaina HAL 不能运行在 msmnile 上，wrapper 的 C API 实参个数也不同。

## 1. 检查对象

| 固件 | 版本 | Android/SDK | 镜像/路径 |
|---|---|---|---|
| XQ-AT52 StoreFront | 58.0.A.3.39 | 10 / 29 | `E:\j9110\XQ-AT52_StoreFront_58.0.A.3.39-R4A` → `work/at52_a11_parts` |
| XQ-AT52 Customized TW | 58.2.A.7.93 | 12 / 31 | `E:\j9110\XQ-AT52_Customized_TW_58.2.A.7.93-R2C` → `work/at52_parts` |
| XQ-BC72 Customized TW | 61.1.A.11.88 | 12 / 31 | `E:\j9110\XQ-BC72_Customized_TW_61.1.A.11.88` → `work/x1iii_a12/parts` |
| J9110 A11 基线 | 55.2.A.4.154 | 11 | `port/A14_v2/vendor_v3.img`（挂载只读） |

（`work/at52_a11_parts` 的命名沿用之前工作目录，实际是 AT52 58.0 的 A10 镜像。）

## 2. wrapper 符号与 C API ABI

### 2.1 导出符号

J9110 A11 `libsonydseehxwrapper.so`（32/64 位相同模式）：

- 构造函数：`_ZN7android10SonyDseeHxC1Eiii` → `SonyDseeHx(int,int,int)`
- 编解码查询：`getHeqCodecType(int)`
- 算法：只有 `heq_init/heq_set/heq_proc`、`heq_*_para`
- 没有 `drx_*`、没有 `getDrxCodecType`

AT52（A10/A12）与 BC72 A12：

- 构造函数：`_ZN7android10SonyDseeHxC1Eiiii` → `SonyDseeHx(int,int,int,int)`
- 编解码查询：`getDrxCodecType(int)`（BC72/AT52 同时保留 HEQ 参数）
- 算法：同时有 `heq_*` 与 `drx_init/drx_set/drx_proc/drx_fft/...`
- 字符串：`dsee drx`、`drx_init failed`、`drx_proc failed`

### 2.2 `createSonyDseeHx` 实参布局（Thumb 反汇编）

J9110 A11（符号地址 `0xcc77`，Thumb）：

```
r0 = sample_rate (>=1)
r1 = codec
r2 = bitrate
r3 = fragment_size (!=0)
[sp+0x20] = channels，入口检查 == 2
[sp+0x24] = format，  入口检查 == 1
```

AT52 A12（`0x2e7a9`）/ BC72 A12（`0x18ea7`）/ AT52 A10（`0x3014b`）：

```
r0 = sample_rate (>=1)
r1 = codec
r2 = bitrate
r3 = fragment_size
[sp+0x20] = out_sample_rate，入口检查 != 0
[sp+0x24] = channels，入口检查 == 2
[sp+0x28] = format，  入口检查 == 1
```

差异：AT52/BC72 在 `fragment_size` 之后插入了 `out_sample_rate`，`channels/format`
整体后移一个实参。J9110 HAL 按 6 个实参调用；替换成 AT52/BC72 wrapper 后：
- 第 6 个实参（J9110 的 `format=1`）会被当作 `channels` 检查，`1 != 2`；
- 第 7 个实参根本没有由 J9110 HAL 压栈，读取为未定义值；
- `createSonyDseeHx` 返回 NULL，DSEE 不可用，且存在崩溃风险。

`processSonyDseeHx` 与 `deleteSonyDseeHx` 的实参个数在两边相同（5 个），但无法弥补
`create` 的 ABI 差异。

## 3. HAL 侧证据

AT52 A12 `audio.primary.kona.so`、AT52 A10 同名 32-bit、BC72 A12
`audio.primary.lahaina.so` 均包含：

```
dsee_ultimate_supported
dsee_out_bits_per_sample
dsee_out_sample_rate
%s(%d) [INF] create SonyDseeHx {sample_rate:%d, out_sample_rate:%d, codec:%x, bitrate:%d fragment_size:%d}
%s: dsee is not supported for 16bit device
%s: dsee is supported for this device %#x
```

J9110 A11 `audio.primary.msmnile.so` 完全没有上述字符串；它的 DSEE 字符串只有：

```
dsee_hx_state
dsee_avg_bitrate
dsee_has_video
dsee_is_se_client
%s(%d) [INF] create SonyDseeHx {sample_rate:%d, codec:%x, bitrate:%d fragment_size:%d}
```

即：J9110 HAL 只有 DSEE HX 的 16-bit 路径；Ultimate 需要的
`out_sample_rate`、`bits_per_sample`、32-bit 输出流和 `dsee_ultimate_supported`
状态机都不存在。

## 4. 平台/依赖不兼容

| | J9110 | AT52 | BC72 |
|---|---|---|---|
| SoC 平台 | msmnile / SM8150 | kona / SM8250 | lahaina / SM8350 |
| 32-bit HAL | `audio.primary.msmnile.so` (733,808 B) | `audio.primary.kona.so` (814,660 B A12 / 800,164 B A10) | `audio.primary.lahaina.so` (657,576 B) |
| 典型独有依赖 | `vendor.qti.hardware.audiohalext@1.0.so` | `libsony3daudioeffect.so`, `libeffects.so`, `libmiscta.so` | 同 AT52 方向 |

audio HAL 与 DSP、mixer、acdb、内核驱动绑定；把 kona/lahaina 的 HAL 放到 msmnile 上
无法初始化。J9110 也没有可用的 msmnile 版 DSEE Ultimate 供体（Xperia 1/5 的 2019
msmnile 机型没有 Ultimate）。

## 5. SoundEnhancement APK 不是瓶颈

AT52、BC72 的 `SoundEnhancement.apk` 与当前 A14 CT72 版本都包含同一组键：

```
KEY_DSEE_ULTIMATE_SUPPORTED
dsee_ultimate_supported
KEY_DSEE_HX_STATE / dsee_hx_state
checkbox_dsee_ultimate
isSupportedDseeUltimate
```

UI 通过 `AudioManager` 参数向 HAL 查询 `dsee_ultimate_supported`。J9110 HAL 不返回该
能力，所以 UI 不会启用 Ultimate。换 APK 或改 UI 不能产生 Ultimate 效果。

## 6. 文件哈希（复核用）

wrapper（32-bit）：

```
1479c120b62e84c1964397ac3f1556bb75ebfbd5842aa9f0c511dcc729fbac57  AT52 A10 lib32
d6a305f568c5b86850a2c59f3b7bae268839070a94e30f2e909133f0a110e1a3  AT52 A12 lib32
fa9468513e4c922d50da462b7917d14f46be8a12151d5351f4f38f54eabc459a  BC72 A12 lib32
71483f54f75c11c371111dd6b7e5b054a989af40d6591e211825145f3fa6281b  J9110 A11 lib32
```

audio HAL（32-bit）：

```
c321a6fe297563b1814b211790ae371308cd6345c2f78fa08ec5d06bafc65f0b  AT52 A10 audio.primary.kona.so
a324803dad6e398771da563ef51da812b0ec61239db9206e02726f65b3df4549  AT52 A12 audio.primary.kona.so
edaed9a473cc74c0a40fa201613981a8c0d9aa41eff0a6ac8c1a8e4ac9604e85  BC72 A12 audio.primary.lahaina.so
5d4b33f5bb05cd507f3406f8b8157cd2ce7f2d32410b64674ecd2b89ceafd395  J9110 A11 audio.primary.msmnile.so
```

参考文件副本在 `E:\j9110\work\at52_dsee_analysis\refs\`（仅分析用，未放入可刷模块）。
AT52/BC72 的 `SoundEnhancement.apk` 也在 `E:\j9110\work\at52_dsee_analysis\`。

## 7. 结论与建议

1. **不要做 04 的可刷模块**：只换 wrapper 会因 ABI 错位导致 DSEE 创建失败；换 HAL 在
   msmnile 上不可行；补 HAL 调用点仍缺 32-bit 输出通路和状态机。
2. **保留 J9110 A11 的 DSEE HX**：当前 `SonyDseeHx(int,int,int)` 路径是稳定的。
3. **BC72 不作为 DSEE 供体**：它的 DSEE 与 AT52 同代，平台更远；BC72 A12 的
   `libstagefright_foundation.so` 只对 Dolby `libswdap` 崩溃分析有用，与 DSEE 无关。
4. 若未来一定要做 Ultimate，只能考虑 HAL 级逆向/重写或自写 soundfx effect；这已超出
   “原厂组件移植”的范围，且需要实机反复调试，不建议在当前 A14 V2 主线中展开。

## 8. 复现方法（只读）

```bash
# 1) unsin + lpunpack（Windows/Git Bash 侧）
unsin.exe -o work/at52_super XQ-AT52_.../super_X-FLASH-ALL-2389.sin
python work/lpunpack2.py work/at52_super/super_X-FLASH-ALL-2389.img work/at52_parts

# 2) WSL 只读挂载
wsl -u root mount -o loop,ro /mnt/e/j9110/work/at52_parts/vendor_a.img /mnt/at52/vendor

# 3) 符号/字符串
nm -D --defined-only .../libsonydseehxwrapper.so | grep -E 'SonyDseeHx|Drx|Heq|drx_|heq_'
strings -a .../audio.primary.kona.so | grep -iE 'dsee|ultimate|out_sample_rate|bits_per_sample'

# 4) Thumb 反汇编（capstone/pyelftools）
#    见本次 session 的 create/process/delete 反汇编输出；关键实参布局见 §2.2
```

## 9. 相关记录

- `E:\j9110\HANDOFF_AUDIO_20261120.md` §3.3（DE72 4 参数结论）
- `E:\j9110\work\audio_kits_20261120\TEST_RESULTS_20261121.md`
- 本目录 `README.md`
