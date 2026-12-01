# libswdap.so 32-bit 补丁记录（2026-11-21）

> 目标：消除 CT72/DE72 Dolby 栈在 J9110 A11 32 位 audio HAL 上的 boot SIGABRT。
> 结果：**显式 abort 已消除，但不足以稳定**；根因在 DMS 2.0 服务与 A11 VNDK 30 的兼容性。

---

## 1. 崩溃原始栈

```
F/libc (5447): Fatal signal 6 (SIGABRT) ... pid 5447 (audio.service)
F/DEBUG: Abort message: 'dms service died, restart current process!'
#00 libc (abort)
#01 liblog (__android_log_default_aborter)
#02 liblog (__android_log_assert)
#03 /vendor/lib/soundfx/libswdap.so (dolby::EffectContext::serviceDeathHandle()+12)
#04 libhidlbase (hidl_binder_death_recipient::binderDied)
```

`serviceDeathHandle()` 的实现（CT72 32-bit libswdap，vaddr 0x116490）：

```
00116490 <_ZN5dolby13EffectContext18serviceDeathHandleEv>:
  116490: b580       push {r7, lr}
  116492: 4903       ldr  r1, [pc, #12]
  116494: 4a03       ldr  r2, [pc, #12]
  116496: 2000       movs r0, #0
  116498: 4479       add  r1, pc
  11649a: 447a       add  r2, pc
  11649c: f105 eaf0  blx  __android_log_assert   ; ← 永远 abort
```

## 2. 补丁

把 `0x11649c` 的 `blx __android_log_assert`（4 字节，Thumb-2）替换为：

```
80 bd 00 bf    ; pop {r7, pc} ; nop
```

- 文件偏移：`0x11549c`（.text vaddr 0x111710，文件偏移 0x110710，差 0x1000）。
- 补丁后反汇编：

```
116490: b580       push {r7, lr}
...
11649c: bd80       pop  {r7, pc}
11649e: bf00       nop
```

- 原文件：CT72 `vendor/lib/soundfx/libswdap.so`，2,237,076 B，
  sha256 `868f1fff51d2ac72bdf9984f9000edc2a4703657aad5a3883031f36e2f79d87e`
- 补丁文件：`E:\j9110\work\ct72_libswdap_patch\libswdap_patched.so`，2,237,076 B，
  sha256 `95f238d028803aefa6b9cdf87f5ef201b7345c5c119019c68373088ce3b8411e`
- 补丁脚本：`E:\j9110\work\ct72_libswdap_patch.py`

## 3. 实机结果（CT72 Dolby 栈 + 补丁）

- `Abort message: 'dms service died, restart current process!'` **不再出现**；
- 但 DMS 2.0 服务仍然在 boot 时崩溃：
  ```
  Abort message: 'Pointer tag for 0x788e27ee00 was truncated ...'
  #02 libstagefright_foundation (android::AMessage::clear())
  ```
- audio HAL 接着以另一个原因 abort：
  ```
  Abort message: 'Failed HIDL return status not checked ... Status(EX_TRANSACTION_FAILED): DEAD_OBJECT'
  ```
- DMS/audio HAL 仍会重启；DMS 2.0 最终能注册，A14 Dolby app 能打开，但 boot 稳定性没有真正解决。
- 结论：**只 patch libswdap 不够**。根因是 CT72 DMS 2.0 服务（A12/VNDK31 构建）在 J9110 A11/VNDK30
  环境里使用了不匹配的 `libstagefright_foundation`，触发 tagged-pointer abort。
  第三方 Magisk 模块用 Motorola A12 的 64-bit `libstagefright_foundation` 解决；
  OEM-only 规则下不能直接用它的文件。

## 4. 已解决（2026-11-21 11:37）

从 `XQ-BC72_Customized_TW_61.1.A.11.88`（Xperia 1 III A12）的
`system/lib64/libstagefright_foundation.so`（219,784 B，
sha256 `eb149641...b349e`）放到 `/vendor/lib64/`，
**DMS 2.0 boot SIGSEGV 与 audio HAL DEAD_OBJECT abort 均消失**，
仅 DMS 进程加载该库，DAP/Dolby UI 正常。详见
`TEST_RESULTS_20261121.md` §10。

## 5. 下一步（给其他 AI）

1. 找 **VNDK 31 / A12 的 64-bit `libstagefright_foundation.so`**（OEM 来源，例如 Motorola rhode A12），
   放到 `/vendor/lib64/libstagefright_foundation.so` 并测试；32 位同理用 A12 32-bit 版本。
2. 或者不再使用 CT72/DE72 DMS 2.0，改用 **06 A11 杜比回退**（DMS 1.0，无 VNDK 问题）。
3. 不要使用 `新建文件夹` 第三方模块里的任何文件；只能只读参考其思路（例如补 support lib）。
4. 本补丁只作为实验记录，**没有加入 01 kit**；当前设备 vendor 已恢复 A11 原状。
