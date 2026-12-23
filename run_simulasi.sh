#!/usr/bin/env bash
set -euo pipefail
GPUINFO=$(nvidia-smi --query-gpu=name,compute_cap,memory.total --format=csv,noheader 2>/dev/null | head -1)
if [ -z "$GPUINFO" ]; then
  echo "ERROR: GPU belum aktif. Aktifkan Accelerator GPU di Settings notebook, lalu jalankan ulang."
  exit 1
fi
echo "GPU: $GPUINFO"
export PATH=/usr/local/cuda/bin:$PATH
if [ -d /kaggle/working ]; then ROOT=/kaggle/working; else ROOT=/content; fi
cd "$ROOT"
if [ ! -d "$ROOT/Kangaroo/.git" ]; then
  rm -rf "$ROOT/Kangaroo"
  git clone --depth 1 https://github.com/JeanLucPons/Kangaroo.git "$ROOT/Kangaroo"
fi
cd "$ROOT/Kangaroo"
sed -i 's|^CUDA *=.*|CUDA = /usr/local/cuda|' Makefile
sed -i 's|^CXXCUDA *=.*|CXXCUDA = /usr/bin/g++|' Makefile
sed -i 's/deviceProp\.computeMode/0/g' GPU/GPUEngine.cu
sed -i 's|^CXXFLAGS   =|CXXFLAGS   = -include stdlib.h -include stdint.h|' Makefile
CCAP=$(echo "$GPUINFO" | awk -F', ' '{print $2}' | tr -d '.,')
make all gpu=1 ccap=$CCAP -j$(nproc)
cat > target.txt <<'EOC'
418b15352d981c01892695aa6d4545b54685cf38d14c00000000000000000000
418b15352d981c01892695aa6d4545b54685cf38d14cffffffffffffffffffff
033f3a63e384ee0b2c911219acb34e93ac3b3152ef8b6ba0a199a737b6aa419253
EOC
./kangaroo -l
if [ -f save.work ]; then
  ./kangaroo -gpu -ws -w save.work -wi 30 -o result.txt -i save.work
else
  ./kangaroo -gpu -ws -w save.work -wi 30 -o result.txt target.txt
fi
echo "=== HASIL ==="
cat result.txt 2>/dev/null || true
