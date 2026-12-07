# No-BTF build（无 BTF 构建）

这个仓库是 [Scene-Port-Hider-by-eBPF](https://github.com/Andrea-lyz/Scene-Port-Hider-by-eBPF) 的**无内核 BTF 改造版**，目标是让模块能在 `CONFIG_DEBUG_INFO_BTF` 未开启的 Android 内核上加载（例如红魔 7S，内核 5.10.81，`/sys/kernel/btf/vmlinux` 不存在）。

## 改了什么

1. `src/hideport.bpf.c`
   - 移除 `#include "vmlinux.h"` 与 `#include <bpf/bpf_core_read.h>`；
   - 只保留 UAPI 头（`linux/types.h`、`linux/bpf.h`）和 libbpf 头；
   - 内置 arm64 `struct pt_regs` 定义；
   - 把原来 3 处 `BPF_CORE_READ(syscall_regs, regs[N])` 改成直接指针访问 `syscall_regs->regs[N]`。
   - 结果：`hideport.bpf.o` 不再包含 `.BTF.ext` CO-RE 重定位，libbpf 加载时**不需要** `/sys/kernel/btf/vmlinux`。
2. `build.sh`：不再强制要求 `src/vmlinux.h`。
3. `tools/build_from_btf.sh`：没有 `btf/vmlinux.btf` 或 `src/vmlinux.h` 时直接继续构建。
4. `customize.sh`：删除安装时的内核 BTF sha256 指纹校验。

## 如何构建

### 方式 A：GitHub Actions（推荐，不需要本地环境）

1. 在 GitHub 上 Fork 本仓库（或新建一个空仓库）；
2. 把本目录所有文件上传到你的仓库（网页拖拽即可，注意 `.github/workflows` 目录也要上去）；
3. 进入仓库 **Actions → Build KernelSU module → Run workflow**；
4. 首次构建需要下载 Android NDK 并编译 libbpf，约 10–20 分钟；完成后在 **Artifacts** 下载 `ScenePortHider_Release`（即 `hideSceneport_module.zip`）。

### 方式 B：本地 WSL / Ubuntu

```bash
sudo apt update
sudo apt install -y curl unzip make git clang llvm lld tar xxd zip pkg-config autoconf automake libtool bzip2 xz-utils bpftool
bash tools/build_from_btf.sh
# 产物：../hideSceneport_module.zip
```

## 安装

KernelSU 管理器 → 模块 → 从本地安装 → 选择 `hideSceneport_module.zip` → 重启。

日志：

```sh
su -c 'cat /data/adb/modules/hideSceneport/hideport.log'
su -c 'ps -A | grep hideport'
```

## 验证加载是否成功

```sh
su
cat /data/adb/modules/hideSceneport/hideport.log
```

正常应看到类似：

```
hidden port: 8788
hidden port: 8765
hidden port: 14731
hidden port: 14754
allowed uid: 0
allowed uid: 1000
allowed uid: 2000
attached connect4 ...
attached bind4 ...
hideport cgroup-connect loaded
```

如果出现 `failed to load BPF object`，把完整日志发出来排查。

## 已知边界

- 只处理本机回环 TCP（127.0.0.0/8、::1）与配置的端口；
- 白名单默认包含 uid 0/1000/2000 + Scene 的 uid，root 身份运行的检测器不受影响；
- 依赖内核 `CONFIG_BPF_SYSCALL`、`CONFIG_CGROUP_BPF`、`CONFIG_KPROBES`（红魔 7S 均已开启）；
- 这是社区改造版，不是作者官方发布。
