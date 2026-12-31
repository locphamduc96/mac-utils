# task-004 — Bộ gõ tiếng Việt gõ giống GoTiengViet

**Status:** Abandoned — owner 2026-11-29 dừng repo này, viết app mới ở `mac-utils-remake` (spec-001 trong `workspace-mac-utils/project-notes/03-specs/`) (trước đó: In Review) · **Date:** 2026-11-26 · **Nguồn:** chat với owner

## Mục tiêu

Owner (2026-11-26): "tôi chỉ cần nó giống được cái gotiengviet là ok, hiện tại nó tệ đủ đường". Đích là gỡ được
GoTiengViet 2.4 (đang chạy trên máy) và gõ tiếng Việt hằng ngày bằng MacUtils. Hai lần sửa trước (task-002, task-003)
sửa theo cảm nhận, không có thước đo chung; lần này lấy chính GoTiengViet làm đáp án và đo bằng máy.

## Phạm vi

- Trong: lớp bắt phím + chèn chữ (`App/Vietnamese/VietnameseInput.swift`, `VietnameseInjector.swift`); cài đặt và
  phím bật / tắt Việt–Anh cho giống GoTiengViet; bộ đo so MacUtils với GoTiengViet trong app thật; bỏ chế độ Input source
  (`InputMethod/`, `VietnameseInputSource.swift`, phần UI liên quan).
- Ngoài: luật dấu của engine (đã khớp Mkey 98,89 % ở task-003i), chỉ sửa khi bộ đo chỉ ra lệch với GoTiengViet; chuột,
  cửa sổ, UI trang khác; gõ tắt, bảng mã khác Unicode.

## Hướng làm

1. **Đọc GoTiengViet.** Cài đặt đang dùng (kiểu gõ, dấu cũ / mới, phím chuyển), rồi decompile bằng REA để hiểu cách nó
   bắt phím và chèn chữ: tầng event tap, cách xoá (backspace hay chọn rồi thay), khoảng nghỉ, xử lý riêng theo app, cách
   né ô gợi ý của Chrome. Chỉ học cơ chế, không chép code.
2. **Bộ ghi sự kiện** (công cụ ngoài app, ở `~/agent-tasks/mac-utils/task-004/`): một tap chỉ nghe, ghi từng sự kiện bộ gõ
   gửi ra (keycode, chuỗi Unicode, cờ, nguồn, thời điểm).
3. **Bộ gõ tự động:** gửi đoạn mẫu như phím thật ở tầng HID vào Ghostty (`cat > file`), Claude Code, Chrome (thanh địa chỉ +
   ô nhập trên trang), Telegram, TextEdit, ở 3 tốc độ; đọc lại chữ (file / Accessibility) và so từng ký tự giữa
   GoTiengViet và MacUtils.
4. **Sửa MacUtils** theo cơ chế đọc được ở bước 1, chạy bộ đo tới khi trùng; cặp lỗi nào tìm ra thì có test chặn tái phát.
5. Owner gõ thật một ngày với GoTiengViet tắt.

Đã bỏ: báo lỗi từng cái (đã làm hai lần, vẫn "tệ đủ đường" vì không có thước đo); bỏ hẳn bộ gõ (owner muốn thay
GoTiengViet).

## Thế nào là xong

| Số | Đích | Đo | Nguồn |
| --- | --- | --- | --- |
| Chữ ra trùng GoTiengViet, đoạn mẫu × 6 ô nhập × 3 tốc độ | 100 % (chỗ lệch phải là mình đúng hơn, có lý do) | | bộ gõ tự động |
| Nuốt / đảo / lặp chữ ở tốc độ nhanh nhất | 0 | | bộ gõ tự động |
| Unit test + engine test | 0 lỗi | | `swift test` + `xcodebuild test` |
| Owner gõ thật, GoTiengViet tắt | owner thấy không kém GoTiengViet | | owner |

## Câu hỏi PO

| # | Câu | a | b | c | Khuyến nghị |
| --- | --- | --- | --- | --- | --- |
| 4 | Cài đặt mặc định của MacUtils | Chép đúng cài đặt GoTiengViet owner đang dùng (kiểu gõ, dấu, phím chuyển) | Giữ cài đặt MacUtils hiện có | — | a: owner đã quen tay với nó |
| 5 | Khi xong task | Tắt GoTiengViet khởi động cùng máy, giữ app để quay lại | Gỡ hẳn GoTiengViet | — | a: gõ thật vài ngày rồi mới gỡ |

## Quyết định PO (2026-11-26)

| # | Chọn | Nghĩa là |
| --- | --- | --- |
| 1 | A | Đo GoTiengViet bằng bộ ghi + bộ gõ tự động, sửa MacUtils tới khi trùng |
| 2 | Bỏ hẳn | Bỏ chế độ Input source, chỉ giữ bắt phím như GoTiengViet |
| 3 | Được decompile | Dùng REA đọc binary GoTiengViet để học cơ chế, không chép code |
| 4 | a | Cài đặt mặc định chép từ GoTiengViet owner đang dùng |
| 5 | a | Xong thì tắt GoTiengViet tự mở cùng máy, giữ app; gỡ sau khi gõ ổn vài ngày |

Owner duyệt bản thiết kế (2026-11-26).

## Task

| Task | Nội dung | Kiểm tra | Ngày công | Status |
| --- | --- | --- | --- | --- |
| task-004a | Đọc GoTiengViet: cài đặt đang dùng, decompile bằng REA; ghi cơ chế vào `~/agent-tasks/mac-utils/task-004/gotiengviet-co-che.md` (tầng tap, cách xoá, khoảng nghỉ, xử lý theo app, ô gợi ý Chrome, phím chuyển, cách nhận phím của chính nó) | Note trả lời đủ 7 ý trên, mỗi ý kèm địa chỉ hàm / bằng chứng | 0,5 | Not Started |
| task-004b | Bộ đo ở `~/agent-tasks/mac-utils/task-004/harness/`: bộ ghi sự kiện, bộ gõ tự động (đoạn mẫu × 6 ô nhập × 3 tốc độ), so ký tự, báo cáo `report-<tên>.md`; chạy GoTiengViet lấy đáp án, chạy MacUtils hiện tại lấy mốc | Hai báo cáo có số; GoTiengViet tự khớp chính nó qua 2 lượt (bộ đo ổn định) | 1 | Not Started |
| task-004c | Sửa MacUtils theo cơ chế ở 004a; bỏ chế độ Input source; cài đặt mặc định chép từ GoTiengViet; test chặn tái phát cho từng lỗi bộ đo tìm ra | `swift test`, `xcodebuild test` 0 lỗi; bộ đo MacUtils trùng đáp án 100 % hoặc lệch có lý do | 1,5 | Not Started |
| task-004d | Cài Release, Codex review, owner gõ thật một ngày với GoTiengViet tắt, rồi bỏ GoTiengViet khỏi khởi động cùng máy | Review sạch P1; owner xác nhận | 0,5 | Not Started |

Tổng 3,5 ngày công. Nhánh `feature/bo-go-giong-gotiengviet` tách từ `feature/viet-lai-toan-bo` (task-003 chưa merge vào
`main`).

### File được sửa (task-004c)

- `App/Vietnamese/VietnameseInput.swift`, `VietnameseInjector.swift`, `VietnameseSettings.swift`; xoá
  `VietnameseInputSource.swift`.
- `App/UI/VietnamesePage.swift`, `OverviewPage.swift`, `GeneralPage.swift`, `MenuBarMenu.swift`, `DesignRenderer.swift`
  (gỡ phần Input source); String Catalog cho chữ bị bỏ / thêm.
- `Packages/MacUtilsKit/Sources/MacUtilsCore/VietnamesePreferences.swift` (bỏ cách gõ, mặc định mới; vẫn đọc được dữ
  liệu cũ) và test của nó; `VietTyping/` chỉ khi bộ đo chỉ ra lệch luật dấu.
- Xoá `InputMethod/`, `Scripts/install-input-method`; bỏ bước cài input source trong `Scripts/install-macutils`.
- `CLAUDE.md` / `AGENTS.md`: bỏ mục Input source, sửa bố cục và lệnh theo `MacUtils.xcodeproj` (file đang tả bố cục cũ
  của LinearMouse).

### Lệnh nghiệm thu

```bash
cd Packages/MacUtilsKit && swift test
xcodebuild test -project MacUtils.xcodeproj -scheme MacUtils -derivedDataPath build/DerivedData \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM=
~/agent-tasks/mac-utils/task-004/harness/run.sh macutils   # so với đáp án GoTiengViet
./Scripts/install-macutils
```

Bộ gõ tự động chiếm bàn phím trong lúc chạy (vài phút / lượt): báo owner trước, mỗi lượt chỉ bật một bộ gõ.

## Rủi ro và chưa biết

- GoTiengViet có thể bỏ qua phím giả (lọc theo nguồn sự kiện) làm bộ gõ tự động không đo được nó; khi đó owner gõ đoạn mẫu
  bằng tay một lần với bộ ghi bật để lấy đáp án, máy chỉ gõ phía MacUtils.
- Hai bộ gõ cùng chạy sẽ giẫm nhau: mỗi lượt đo chỉ bật một bên.
- Bộ gõ tự động chiếm bàn phím vài phút mỗi lượt: chạy khi owner không dùng máy, báo trước.
- Ô gợi ý tự hoàn thành (Chrome, Spotlight) là chỗ dễ lệch nhất.
