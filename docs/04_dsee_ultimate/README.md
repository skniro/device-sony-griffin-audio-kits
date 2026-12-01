# 04 - DSEE Ultimate（仅分析，不做可刷模块）

**结论（2026-11-21 复核）：不可行。** 不是“换一个 `libsonydseehxwrapper.so`”能解决的；
Xperia 1 II（XQ-AT52）和 Xperia 1 III（XQ-BC72）的 DSEE Ultimate 都依赖各自平台的
audio HAL 内部数据通路，J9110（msmnile / SM8150）的 A11 HAL 没有这条通路，也没有可用的
msmnile 供体 HAL。保留当前 A11 的 DSEE HX（`SonyDseeHx(int,int,int)`）即可。

详细证据与哈希：`AT52_BC72_DSEE_ANALYSIS_20261121.md`（同目录）。

## 复核过的原厂固件

| 固件 | 版本 / Android | 32-bit wrapper | audio HAL | Ultimate |
|---|---|---|---|---|
| J9110 A11（当前 vendor_v3 基线） | 55.2.A.4.154 / 11 | `SonyDseeHx(int,int,int)`、`getHeqCodecType`、仅 HEQ | `audio.primary.msmnile.so` | 无 |
| XQ-AT52 StoreFront | 58.0.A.3.39 / 10（SDK29） | `SonyDseeHx(int,int,int,int)`、`getDrxCodecType`、DRX | `audio.primary.kona.so` | 有 |
| XQ-AT52 Customized TW | 58.2.A.7.93 / 12（SDK31） | 同上（4 参数 + DRX） | `audio.primary.kona.so` | 有 |
| XQ-BC72 Customized TW | 61.1.A.11.88 / 12（SDK31） | 同上（4 参数 + DRX） | `audio.primary.lahaina.so` | 有 |

## 为什么不能只换 wrapper

反汇编 `createSonyDseeHx` 的实参布局：

- J9110 A11（6 个实参）：
  `sample_rate, codec, bitrate, fragment_size, channels(=2), format(=1)`
- AT52 / BC72（7 个实参）：
  `sample_rate, codec, bitrate, fragment_size, out_sample_rate(!=0), channels(=2), format(=1)`

AT52/BC72 在第 5 个位置插入了 `out_sample_rate`，后面两个参数整体后移。J9110 HAL 按 6 个
实参调用；若直接换成 AT52/BC72 的 wrapper，`channels`/`format` 会错位，wrapper 的入口检查
（`channels == 2`）不通过，`createSonyDseeHx` 返回 NULL，DSEE 直接不可用；更糟的是读取
了调用方没有压栈的参数，存在未定义行为/崩溃风险。

`processSonyDseeHx` / `deleteSonyDseeHx` 的参数个数相同，但这救不了 `create` 的 ABI 差异。

## 为什么不能只改 HAL 调用点 / 换 HAL

AT52/BC72 的 Ultimate 逻辑在 **audio HAL 内部**，不只在 wrapper：

- HAL 字符串包含 `dsee_ultimate_supported`、`dsee_out_bits_per_sample`、
  `dsee_out_sample_rate`、`dsee is not supported for 16bit device`、
  `create SonyDseeHx {sample_rate, out_sample_rate, ...}`。
- J9110 A11 HAL 完全没有这些字符串/状态机，只有 `dsee_hx_state`、`dsee_avg_bitrate`、
  `dsee_has_video`、`dsee_is_se_client`（DSEE HX 路径）。
- 就算把 J9110 HAL 的 `createSonyDseeHx` 调用点补成 7 个参数，J9110 HAL 仍按 16-bit
  输出流分配缓冲、没有 `out_sample_rate` / `bits_per_sample` 的 32-bit 数据通路，
  wrapper 的 DRX 输出会与 HAL 的缓冲区/流配置不匹配。
- 直接换 `audio.primary.kona.so` / `audio.primary.lahaina.so` 也不行：J9110 是
  msmnile（SM8150），AT52 是 kona（SM8250），BC72 是 lahaina（SM8350）；HAL 与
  DSP/mixer/acdb/内核绑定，依赖库也不同（AT52/BC72 需要 `libsony3daudioeffect`、
  `libeffects`、`libmiscta` 等）。在 msmnile 上无法初始化。

## BC72 的结论

BC72（Xperia 1 III）A12 的 DSEE Ultimate 实现与 AT52 同一代（4 参数 wrapper + DRX +
HAL 内 `dsee_ultimate_supported` / 32-bit 通路），**不能给 J9110 用**；lahaina 平台比
kona 离 msmnile 更远。BC72 A12 对当前项目唯一有用的部分是它的 VNDK31
`libstagefright_foundation.so`（用于 Dolby `libswdap` 的 tagged-pointer 崩溃），与 DSEE 无关。

## 为什么 UI/APK 不是关键

AT52、BC72 与当前 A14 CT72 的 `SoundEnhancement.apk` 都包含同一组键：
`KEY_DSEE_ULTIMATE_SUPPORTED`、`dsee_ultimate_supported`、`dsee_hx_state`、
`checkbox_dsee_ultimate`、`isSupportedDseeUltimate`。UI 已经具备 Ultimate 开关；它通过
`AudioManager` 参数向 HAL 查询 `dsee_ultimate_supported`。J9110 A11 HAL 不返回该能力，
所以 UI 不会显示/启用 Ultimate。**缺的是 HAL，不是 APK。**

## 理论上仅剩的非组件移植路线（不建议）

1. **二进制移植** AT52/BC72 HAL 的 `dsee_*` 函数到 J9110 HAL：需要匹配两代 HAL 的
   内部结构体、输出流回调和 32-bit 缓冲布局；无源码、风险高，不属于“原厂组件替换”。
2. **自写 soundfx effect**，直接调用 AT52 wrapper 的 DRX C API：接口未公开，标准
   AudioEffect 路径主要是 16-bit，收益有限，且属于新开发而非 OEM 移植。

两条都不在本次范围内；不做可刷模块。保持 04 为 analysis-only。
