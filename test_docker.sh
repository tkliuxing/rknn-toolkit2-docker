#!/bin/bash
# rknn-toolkit2 Docker image usability tests

IMAGE="rknn-toolkit2"
PASS=0
FAIL=0

run_test() {
    local name="$1"
    local cmd="$2"
    printf "%-50s" "[$name]"
    output=$(docker run --rm "$IMAGE" bash -c "$cmd" 2>&1)
    if [ $? -eq 0 ]; then
        echo "PASS"
        PASS=$((PASS + 1))
    else
        echo "FAIL"
        echo "  Output: $output"
        FAIL=$((FAIL + 1))
    fi
}

echo "=========================================="
echo " rknn-toolkit2 Docker Image Tests"
echo "=========================================="
echo ""

# 1. Basic environment
run_test "Python available" "python3 --version"
run_test "pip available" "pip --version"

# 2. Core package imports
run_test "import rknn.api" "python3 -c 'from rknn.api import RKNN'"
run_test "import numpy" "python3 -c 'import numpy; print(numpy.__version__)'"
run_test "import torch" "python3 -c 'import torch; print(torch.__version__)'"
run_test "import onnx" "python3 -c 'import onnx; print(onnx.__version__)'"
run_test "import onnxruntime" "python3 -c 'import onnxruntime; print(onnxruntime.__version__)'"
run_test "import cv2" "python3 -c 'import cv2; print(cv2.__version__)'"
run_test "import scipy" "python3 -c 'import scipy; print(scipy.__version__)'"
run_test "import PIL" "python3 -c 'from PIL import Image; print(Image.__version__)'"

# 3. RKNN API basic workflow
run_test "RKNN create & config" "python3 -c '
from rknn.api import RKNN
rknn = RKNN()
rknn.config(target_platform=\"rk3588\")
print(\"config OK\")
rknn.release()
'"

run_test "RKNN supported platforms" "python3 -c '
from rknn.api import RKNN
rknn = RKNN()
# Verify config accepts known platforms without error
for p in [\"rk3588\", \"rk3576\", \"rk3566\"]:
    rknn.config(target_platform=p)
rknn.release()
print(\"all platforms OK\")
'"

# 4. ONNX model create & export (end-to-end sanity check)
run_test "ONNX model create & load" "python3 -c '
import numpy as np
import onnx
from onnx import helper, TensorProto

# Create a minimal ONNX model: Y = X + 1
X = helper.make_tensor_value_info(\"X\", TensorProto.FLOAT, [1, 3])
Y = helper.make_tensor_value_info(\"Y\", TensorProto.FLOAT, [1, 3])
const = helper.make_tensor(\"one\", TensorProto.FLOAT, [1], [1.0])
node = helper.make_node(\"Add\", [\"X\", \"one\"], [\"Y\"])
graph = helper.make_graph([node], \"test\", [X], [Y], [const])
model = helper.make_model(graph, opset_imports=[helper.make_opsetid(\"\", 13)])
onnx.save(model, \"/tmp/test.onnx\")
onnx.checker.check_model(\"/tmp/test.onnx\")
print(\"onnx model OK\")
'"

# 5. RKNN load ONNX model
run_test "RKNN load ONNX model" "python3 -c '
import numpy as np
import onnx
from onnx import helper, TensorProto
from rknn.api import RKNN

# Create minimal ONNX model
X = helper.make_tensor_value_info(\"X\", TensorProto.FLOAT, [1, 3, 8, 8])
Y = helper.make_tensor_value_info(\"Y\", TensorProto.FLOAT, [1, 3, 8, 8])
node = helper.make_node(\"Relu\", [\"X\"], [\"Y\"])
graph = helper.make_graph([node], \"test\", [X], [Y])
model = helper.make_model(graph, opset_imports=[helper.make_opsetid(\"\", 13)])
onnx.save(model, \"/tmp/relu.onnx\")

rknn = RKNN()
rknn.config(target_platform=\"rk3588\")
ret = rknn.load_onnx(model=\"/tmp/relu.onnx\")
if ret != 0:
    raise RuntimeError(f\"load_onnx failed: {ret}\")
print(\"load_onnx OK\")
rknn.release()
'"

# 6. RKNN build (onnx -> rknn conversion)
run_test "RKNN build (ONNX->RKNN)" "python3 -c '
import numpy as np
import onnx
from onnx import helper, TensorProto
from rknn.api import RKNN

X = helper.make_tensor_value_info(\"X\", TensorProto.FLOAT, [1, 3, 8, 8])
Y = helper.make_tensor_value_info(\"Y\", TensorProto.FLOAT, [1, 3, 8, 8])
node = helper.make_node(\"Relu\", [\"X\"], [\"Y\"])
graph = helper.make_graph([node], \"test\", [X], [Y])
model = helper.make_model(graph, opset_imports=[helper.make_opsetid(\"\", 13)])
onnx.save(model, \"/tmp/relu.onnx\")

rknn = RKNN()
rknn.config(target_platform=\"rk3588\")
rknn.load_onnx(model=\"/tmp/relu.onnx\")
ret = rknn.build(do_quantization=False)
if ret != 0:
    raise RuntimeError(f\"build failed: {ret}\")
ret = rknn.export_rknn(\"/tmp/relu.rknn\")
if ret != 0:
    raise RuntimeError(f\"export failed: {ret}\")
print(\"build & export OK\")
rknn.release()
'"

# 7. Volume mount test
printf "%-50s" "[Volume mount]"
output=$(docker run --rm -v /tmp:/mnt "$IMAGE" python3 -c 'import os; assert os.path.isdir("/mnt"); print("mount OK")' 2>&1)
if [ $? -eq 0 ]; then
    echo "PASS"
    PASS=$((PASS + 1))
else
    echo "FAIL"
    echo "  Output: $output"
    FAIL=$((FAIL + 1))
fi

# 8. Architecture check
run_test "Architecture is aarch64" "python3 -c '
import platform
arch = platform.machine()
assert arch == \"aarch64\", f\"Expected aarch64, got {arch}\"
print(f\"arch: {arch}\")
'"

echo ""
echo "=========================================="
echo " Results: $PASS passed, $FAIL failed"
echo "=========================================="
exit $FAIL
