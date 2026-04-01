# rknn-toolkit2 Docker (ARM64)

在 Apple Silicon Mac 上通过 Docker 运行 [rknn-toolkit2](https://github.com/airockchip/rknn-toolkit2)，用于将 ONNX/PyTorch/TensorFlow 模型转换为 RKNN 格式，部署到 Rockchip NPU（RK3588、RK3576、RK3566 等）。

## 环境信息

| 组件 | 版本 |
|------|------|
| 基础镜像 | Ubuntu 22.04 (arm64) |
| Python | 3.10 |
| rknn-toolkit2 | 2.3.2 |
| PyTorch | 2.2.0 (CPU) |
| ONNX | 1.16.1 |
| OnnxRuntime | 1.16.0+ |

## 前置要求

- macOS (Apple Silicon)
- [Docker Desktop](https://www.docker.com/products/docker-desktop/)

## 快速开始

### 构建镜像

```bash
docker build -t rknn-toolkit2 .
```

### 运行容器

```bash
# 交互式进入容器，挂载当前目录到 /workspace
docker run -it --rm -v $(pwd):/workspace rknn-toolkit2
```

### 模型转换示例

```python
from rknn.api import RKNN

rknn = RKNN()
rknn.config(target_platform='rk3588')
rknn.load_onnx(model='your_model.onnx')
rknn.build(do_quantization=False)
rknn.export_rknn('your_model.rknn')
rknn.release()
```

## 测试

运行测试脚本验证镜像可用性：

```bash
bash test_docker.sh
```

测试覆盖：

- 基础环境（Python、pip）
- 核心依赖导入（rknn、numpy、torch、onnx、cv2 等）
- RKNN API 功能（创建实例、多平台配置）
- 端到端模型转换（ONNX 创建 -> RKNN 加载 -> build -> 导出）
- Docker 卷挂载与架构验证

## 项目结构

```
.
├── Dockerfile        # 镜像构建文件
├── test_docker.sh    # 可用性测试脚本
└── README.md
```

## 注意事项

- 此镜像用于**模型转换**（开发机），不包含 NPU 硬件驱动，无法进行板端推理
- 板端推理请使用 [rknn-toolkit-lite2](https://github.com/airockchip/rknn-toolkit2/tree/master/rknn-toolkit-lite2)
- apt 源默认使用阿里云镜像加速，如需修改请编辑 Dockerfile 中的 `sed` 命令
