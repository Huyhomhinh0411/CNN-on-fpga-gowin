import numpy as np
from PIL import Image
from sklearn.linear_model import LogisticRegression
import os

# ==============================================================================
# CẤU HÌNH "HẠT NHÂN"
# ==============================================================================
NUM_CLASSES  = 6
INPUT_SIZE   = 16
PROM_SIZE    = 64
TARGET_MAX_VAL = 20000 # Ép giá trị lớn nhất lên mức này (Max FPGA int16 là 32767)

def train_and_export():
    print("=== TRAIN AI: CHẾ ĐỘ DYNAMIC SCALING (FIX BIAS=0) ===")
    
    X = []
    y = []
    
    # --- 1. Đọc & Xử lý ảnh ---
    print("\n[1] Đang xử lý ảnh...")
    for i in range(NUM_CLASSES):
        img_path = f"{i}.png"
        if not os.path.exists(img_path): img_path = f"{i}.jpg"
        if not os.path.exists(img_path): print(f"Thiếu ảnh {i}"); return

        try:
            img = Image.open(img_path).convert('RGB')
            img_prom = img.resize((PROM_SIZE, PROM_SIZE), Image.LANCZOS)
            r, g, b = img_prom.split()
            img_ai = g.resize((INPUT_SIZE, INPUT_SIZE), Image.NEAREST)
            X.append(np.array(img_ai).flatten())
            y.append(i)
        except Exception as e: print(e); return

    # --- 2. Train với C CỰC LỚN ---
    # C=1e9 (Một tỷ) -> Tắt Regularization -> Bias sẽ dao động mạnh
    print("\n[2] Training (C=1,000,000,000)...")
    X_train = np.repeat(X, 10, axis=0)
    y_train = np.repeat(y, 10, axis=0)
    
    clf = LogisticRegression(random_state=0, C=1e9, max_iter=10000, solver='liblinear')
    clf.fit(X_train, y_train)
    
    # --- 3. DYNAMIC SCALING (Tự động tính toán) ---
    print("\n[3] Tính toán Dynamic Scale...")
    
    # Lấy giá trị thực lớn nhất trong cả Weights và Bias
    raw_max_w = np.max(np.abs(clf.coef_))
    raw_max_b = np.max(np.abs(clf.intercept_))
    raw_max = max(raw_max_w, raw_max_b)
    
    print(f"   - Max Weight (Raw): {raw_max_w:.8f}")
    print(f"   - Max Bias (Raw):   {raw_max_b:.8f}")
    
    if raw_max == 0:
        print("   !!! LỖI: Mô hình không học được gì (Toàn số 0). Kiểm tra lại ảnh đầu vào!")
        return

    # Tính Scale Factor để ép giá trị lớn nhất thành TARGET_MAX_VAL
    dynamic_scale = TARGET_MAX_VAL / raw_max
    print(f"   -> Đã tìm được Scale Factor chuẩn: {dynamic_scale:.2f}")
    
    # Áp dụng Scale
    weights_int = (clf.coef_ * dynamic_scale).astype(int)
    bias_int    = (clf.intercept_ * dynamic_scale).astype(int)
    
    print("\n   -> KẾT QUẢ BIAS SAU KHI FIX (Phải khác 0):")
    print(f"      {bias_int}")
    
    # --- 4. Simulation Check ---
    print("\n[4] Kiểm tra giả lập...")
    correct = 0
    for idx, sample in enumerate(X):
        scores = np.dot(weights_int, sample) + bias_int
        pred = np.argmax(scores)
        if pred == y[idx]: correct += 1
        print(f"   Ảnh {y[idx]} -> Đoán {pred} | Scores: {scores}")

    print(f"   -> Accuracy: {(correct/len(X))*100:.1f}%")

    # --- 5. XUẤT CODE BIAS (COPY VÀO AI_CORE.V) ---
    print("\n" + "="*50)
    print("COPY ĐOẠN NÀY VÀO FILE 'ai_core.v' (Thay thế initial cũ):")
    print("="*50)
    print("    initial begin")
    for i in range(NUM_CLASSES):
        print(f"        bias_vals[{i}] = {bias_int[i]};")
    print("    end")
    print("="*50 + "\n")

    # --- 6. XUẤT FILE WEIGHTS ---
    print("[5] Ghi file weights_rom.v...")
    with open("weights_rom.v", "w") as f:
        f.write("module weights_rom (input [7:0] addr, output reg signed [15:0] w0, w1, w2, w3, w4, w5);\n")
        f.write("    always @(*) case(addr)\n")
        for i in range(INPUT_SIZE * INPUT_SIZE):
            ws = weights_int[:, i]
            f.write(f"        8'd{i}: begin w0={ws[0]}; w1={ws[1]}; w2={ws[2]}; w3={ws[3]}; w4={ws[4]}; w5={ws[5]}; end\n")
        f.write("        default: begin w0=0; w1=0; w2=0; w3=0; w4=0; w5=0; end\n")
        f.write("    endcase\nendmodule\n")

if __name__ == "__main__":
    train_and_export()