# task-003 — Viết lại toàn bộ MacUtils, bỏ nền LinearMouse

**Status:** Abandoned — owner 2026-11-29 dừng repo này, viết app mới ở `mac-utils-remake` (spec-001 trong `workspace-mac-utils/project-notes/03-specs/`) (trước đó: In Progress) · **Date:** 2026-11-12 · **Nguồn:** chat với owner

Owner (2026-11-12): "tôi muốn bạn viết lại UI toàn app, và các app cũng tìm hiểu cơ chế và viết lại hết thay vì dựa dẫm
vào code cũ".

## Hiện trạng

| Phần | Code | Dòng |
| --- | --- | --- |
| Nền LinearMouse (chuột, cuộn, nút, Logitech HID++, auto scroll, hover focus, UI cài đặt, 30 ngôn ngữ) | upstream | ~46.000 app + ~8.300 `Modules/` |
| Cửa sổ, bộ gõ, input source | tự viết | ~3.000 |
| Thư viện ngoài | Sparkle, Defaults, LaunchAtLogin, PublishedObject, JSONPatcher, AppMover, LRUCache, Version | — |

Owner thực sự dùng (đọc từ máy 2026-11-12): chuột VXE Mouse 1K (USB dongle, không phải Logitech), bàn phím
"BT Keyboard-1503" có con trỏ, trackpad MacBook. Cấu hình LinearMouse: tốc độ con trỏ 0,22, cuộn mượt (easeInOut),
tốc độ / gia tốc cuộn dọc. Trước đây còn dùng Scroll Reverser (đảo chiều cuộn chuột, giữ trackpad tự nhiên) và Rectangle.

## Mục tiêu

Một app MacUtils mới, toàn bộ code tự viết sau khi tìm hiểu cơ chế macOS, không còn file nào của LinearMouse và
không thư viện ngoài. Giao diện thiết kế lại từ đầu.

## Thiết kế

### Cấu trúc

```
App/                      SwiftUI: thanh menu, cửa sổ cài đặt, xin quyền (Xcode project mới, synchronized folder)
Packages/MacUtilsKit/     SwiftPM, chạy `swift test` không cần Xcode
  Typing/                 engine gõ hiện có (đã tự viết), chỉ Foundation
  Window/                 toán khung + AX + phím tắt toàn cục
  Mouse/                  thiết bị HID, con trỏ, cuộn
  Core/                   lưu cài đặt (UserDefaults + Codable), quyền Accessibility, mở lúc đăng nhập
InputMethod/              input source "MacUtils Tiếng Việt", build từ chính package
```

- Bundle id giữ `com.rhodo.MacUtils` (cài đè lên bản cũ, giữ cài đặt bộ gõ). Tên module mới `MacUtils`.
- Deployment target: macOS 26 (dùng được Liquid Glass và SwiftUI mới).
- Thay thư viện: `Defaults` → wrapper UserDefaults tự viết; `LaunchAtLogin` → `SMAppService`; Sparkle / AppMover / JSONPatcher
  … bỏ hẳn.
- Giao diện: tiếng Việt + tiếng Anh (String Catalog), theo ngôn ngữ hệ thống, đổi được trong app.

### Chuột: cơ chế cần viết lại

| Tính năng | Cơ chế macOS | Kiểm tra |
| --- | --- | --- |
| Danh sách thiết bị, phân loại chuột / trackpad, cắm rút | `IOHIDManager` khớp Generic Desktop Mouse / Pointer, đọc vendor / product / transport / tên | unit test bộ khớp + thử cắm rút dongle VXE |
| Tốc độ + tắt gia tốc con trỏ theo thiết bị | SPI `IOHIDEventSystemClient` → `IOHIDServiceClientSetProperty` (`HIDPointerResolution`, `HIDPointerAcceleration`, `HIDUseLinearScalingMouseAcceleration`); áp lại khi cắm thiết bị, thức dậy, System Settings ghi đè | đo quãng di chuyển con trỏ trước / sau; unit test ánh xạ thanh trượt → giá trị |
| Đảo chiều cuộn chỉ cho chuột | event tap `scrollWheel`; tách trackpad bằng `scrollWheelEventIsContinuous` + scroll / momentum phase; gán sự kiện cho thiết bị bằng giá trị wheel vừa nhận từ `IOHIDManager` | test phân loại sự kiện; owner cuộn chuột + trackpad |
| Tốc độ, gia tốc cuộn | nhân / cong hoá delta dòng + pixel trong tap | unit test đường cong |
| Cuộn mượt | mỗi nấc bánh xe → đích; `CVDisplayLink` sinh chuỗi sự kiện cuộn pixel liên tục có phase began / changed / ended + đuôi quán tính | unit test engine theo thời gian giả; owner cuộn Chrome, Xcode, Finder |
| Nút 4 / 5 → Back / Forward (bật / tắt được) | event tap `otherMouseDown/Up` nút 3 / 4 → nuốt sự kiện, gửi `⌘[` / `⌘]` (hoặc swipe event nếu app hỗ trợ) | unit test ánh xạ + thử Chrome, Finder |

Không làm (có ở LinearMouse, owner không dùng): Logitech HID++ / DPI / pin, auto scroll, cử chỉ nút, hover focus, chống
double-click, luật theo app / màn hình, file cấu hình JSON.

### Cửa sổ và bộ gõ

Đã là code tự viết; chuyển sang package mới, bỏ phụ thuộc `Defaults`, giữ nguyên hành vi và toàn bộ test (kể cả bộ
~92 nghìn chuỗi phím).

Cửa sổ thêm bộ bố cục như Rectangle (tự viết phép tính, tham khảo hành vi): nửa trái / phải / trên / dưới, 4 góc, 1/3
trái / giữa / phải, 2/3 trái / phải, phóng to, Almost Maximize, cao tối đa, giữa, nửa giữa, 2/3 giữa, to hơn / nhỏ hơn,
màn hình kế / trước, trả kích thước cũ. Mỗi mục có phím tắt mặc định kiểu Rectangle và bật / tắt riêng; mặc định chỉ bật
`⌃⌥C` Almost Maximize và `⌃⌥X` Center Two Thirds. Đổi phím trong app (bộ ghi phím tự viết), báo khi trùng phím.

### Giao diện

- Thanh menu: một biểu tượng (V / E khi bộ gõ bật, biểu tượng app khi tắt); menu: Việt / Anh, kiểu gõ, chuột đang
  cắm, mở cài đặt, thoát.
- Cửa sổ cài đặt: sidebar Tổng quan · Chuột · Cuộn · Cửa sổ · Tiếng Việt · Chung. Trang Chuột / Cuộn chọn thiết bị ngay
  trong trang (không còn toolbar chọn thiết bị / app / màn hình). Trang Tổng quan: trạng thái quyền, thiết bị, phím tắt.
- Xin quyền Accessibility: một màn hướng dẫn, tự nhận khi được cấp.
- Demo trước khi làm thật: dựng các trang bằng SwiftUI với dữ liệu giả (chính là view sẽ dùng thật), chụp PNG sáng /
  tối, Việt / Anh vào `project-notes/06-reports/assets/2026-11-12-ui-moi/`, đưa lên một trang Vercel (Svelte + Vite) để
  owner duyệt. Trong lúc owner duyệt vẫn làm tiếp phần lõi (003a, 003c, 003d, 003e); UI thật (003f) chờ owner duyệt.

## Task

| Task | Nội dung | Kiểm tra | Ngày công | Status |
| --- | --- | --- | --- | --- |
| task-003a | Khung mới: Xcode project + `MacUtilsKit`, Core (cài đặt, quyền, login item), chuyển Typing / Window / bộ gõ / input source sang; app chạy được với bộ gõ + cửa sổ | `swift test` + `xcodebuild test` qua; bộ gõ và phím cửa sổ chạy như bản cũ | 1,5 | In Progress — bản 0.2 đã cài vào `/Applications` (2026-11-12), chờ owner thử bộ gõ + phím cửa sổ |
| task-003b | Design: view SwiftUI mọi trang với dữ liệu giả, ảnh sáng / tối, Việt / Anh, trang Vercel để duyệt | owner duyệt trên trang Vercel | 1 | Done — owner 2026-11-12: "có vẻ ok rồi" |
| task-003c | Chuột: thiết bị HID, tốc độ / gia tốc con trỏ | unit test + đo con trỏ trên VXE và BT Keyboard | 1,5 | Not Started |
| task-003d | Cuộn: đảo chiều, tốc độ, gia tốc, cuộn mượt | unit test engine + cuộn thật chuột / trackpad | 2 | Not Started |
| task-003e | Nút 4 / 5 Back / Forward; bộ bố cục cửa sổ đầy đủ, bật / tắt từng mục, đổi phím, trả kích thước cũ | unit test bố cục + bộ ghi phím; thử thật | 2 | Not Started |
| task-003f | UI thật đủ các trang theo design đã duyệt, Việt + Anh | ảnh `UISnapshotTests` mới cả hai ngôn ngữ | 2 | Not Started |
| task-003i | So khớp bộ gõ với Mkey / OpenKey (owner 2026-11-12: "nó phải gõ tiếng việt tốt… nếu bản của mình y hệt mkey hoặc openkey rồi thì có thể bỏ qua"); sửa chỗ mình sai | ≥ 98% chuỗi tiếng Việt khớp, mọi chỗ lệch còn lại có lý do | 1 | Done — 98,89% khớp, phần lệch đều do mình đúng hơn hoặc theo yêu cầu owner |
| task-003g | Gỡ LinearMouse: code, `Modules/`, bản dịch, thư viện, `Documentation/`, workflow CI, script npm; viết lại README, CLAUDE.md, ThirdPartyNotices; bỏ remote `upstream`, tag `linearmouse-fork-final` ở commit cuối của fork | build sạch, `grep -ri linearmouse` chỉ còn ghi chú lịch sử | 0,5 | Not Started |
| task-003h | Cài Release, smoke, Codex review, ghi kết quả | review clean, owner nghiệm thu | 0,5 | Not Started |

Tổng khoảng 11 ngày công. Làm trên nhánh `feature/viet-lai-toan-bo`, merge `--no-ff` vào `main` khi owner nghiệm thu.
Trong lúc làm, bản cũ đang cài ở `/Applications` vẫn dùng bình thường.

## Câu hỏi PO

| # | Câu | a | b | c | Khuyến nghị |
| --- | --- | --- | --- | --- | --- |
| 1 | macOS tối thiểu | 14 Sonoma | 15 Sequoia | 26 | b: chỉ chạy trên máy owner (macOS 27), dùng được SwiftUI / Observation mới, vẫn còn dư để đổi máy |
| 2 | Nút chuột | Không làm | Nút 4 / 5 → Back / Forward | Gán nút bất kỳ → phím tắt | a nếu chuột VXE đã tự làm Back / Forward; b nếu chưa |
| 3 | Cửa sổ | Giữ 2 phím `⌃⌥C`, `⌃⌥X` | Thêm đổi phím trong app + "bấm lần nữa trả kích thước cũ" | Thêm cả bộ nửa trái / phải / trên / dưới như Rectangle | b |
| 4 | Ngôn ngữ giao diện | Chỉ tiếng Việt | Việt + Anh | — | a |
| 5 | Demo UI | Owner xem ảnh demo rồi mới làm UI thật | Làm một mạch, owner xem lúc nghiệm thu | — | a |
| 6 | Cài đặt chuột cũ | Đặt lại từ đầu trong app mới | Nhập một lần từ `~/.config/mac-utils/mouse.json` | — | a: chỉ vài số, đơn vị cũng đổi |

## Quyết định PO (2026-11-12)

| # | Chọn | Nghĩa là |
| --- | --- | --- |
| 1 | c | macOS 26 tối thiểu |
| 2 | b | Nút 4 / 5 → Back / Forward, có công tắc bật / tắt |
| 3 | c | Đủ bộ bố cục như Rectangle; mặc định chỉ bật `⌃⌥C`, `⌃⌥X`, còn lại người dùng tự bật |
| 4 | b | Giao diện Việt + Anh |
| 5 | a | Design trước, đưa lên trang Vercel cho owner duyệt rồi mới làm UI thật |
| 6 | a | Không nhập cài đặt chuột / cuộn cũ của LinearMouse; app mới bắt đầu từ mặc định |

Owner duyệt plan bằng câu trả lời trên (2026-11-12).

## Đã làm

- `Packages/MacUtilsKit` (SwiftPM, macOS 26, Swift 6): `VietTyping` (engine chuyển nguyên từ bản cũ, thêm `public`),
  `MacUtilsCore` (bố cục cửa sổ 24 mục, `KeyCombo` + phím mặc định, bộ nhận ⌃⇧, ánh xạ phím, lưu cài đặt tiếng Việt /
  cửa sổ / chuột). Cài đặt tiếng Việt giữ đúng khoá và định dạng của bản 0.1 (có test đọc dữ liệu cũ).
- `MacUtils.xcodeproj` mới (synchronized folder `App/`, không thư viện ngoài, Swift 6, MainActor mặc định),
  `Configs/MacUtils.xcconfig`. App SwiftUI: `MenuBarExtra` + cửa sổ cài đặt 5 trang (Tổng quan, Tiếng Việt, Cửa sổ,
  Chuột, Chung), cửa sổ xin quyền, `SMAppService` thay LaunchAtLogin, String Catalog Việt + Anh (`Scripts/check-strings`).
- Design: `DesignRenderer` (chỉ bản Debug, `-renderDesign <dir>`) chụp cửa sổ thật qua window server với dữ liệu mẫu.
  Ảnh: `project-notes/06-reports/assets/2026-11-12-ui-moi/` (44 ảnh, không commit). Trang duyệt SvelteKit:
  `project-notes/06-reports/ui-review/`, deploy Vercel (build trên máy rồi `vercel deploy --prebuilt --prod`).
- Cài thay app đang dùng (owner 2026-11-12: "giờ ta chạy thay thế các app hiện tại có được không nhỉ?"): tắt
  GoTiengViet + Rectangle, cài 0.2 bằng `Scripts/install-macutils` (script đã chuyển sang `MacUtils.xcodeproj` và
  `Packages/MacUtilsKit`). Bản 0.1 cất trong scratchpad của chat. LinearMouse + Scroll Reverser vẫn chạy tới khi xong
  003c–003e. Ký bằng "MacUtils Local Signing" nên quyền Trợ năng được giữ; event tap của MacUtils đã lên
  (`CGGetEventTapList`: keyDown + flagsChanged, enabled).
- Icon thanh menu to hơn: chữ V / E viền 15pt → 18pt, ảnh cao 22pt (ảnh so cỡ:
  `project-notes/06-reports/assets/2026-11-12-icon-menu-bar/`).
- macOS 26+ không cho app tự bật input source bên thứ ba (`TISEnableInputSource` trả `noErr` nhưng không bật), nên
  máy chưa thêm "MacUtils Tiếng Việt" trong Cài đặt hệ thống thì app lùi về Bắt phím. Trước đây app lùi lặng lẽ (owner
  2026-11-12: "tại sao tôi không bật input source mac os được?"); giờ trang Tiếng Việt hiện cảnh báo + hướng dẫn + nút mở
  Cài đặt Bàn phím, trang Chung báo "Chưa thêm vào Nguồn nhập", và khi owner thêm xong app tự chuyển sang Input source
  (nghe `kTISNotifyEnabledKeyboardInputSourcesChanged`).
- Lỗi gõ chữ có dấu trong Claude Code ở chế độ Bắt phím: Claude Code xử lý kém cặp backspace + ký tự thay thế mà mọi
  bộ gõ kiểu này gửi (có nhiều issue về Unikey / OpenKey / EVKey); chế độ Input source không gửi backspace nên tránh được.

- Owner 2026-11-12, sau khi thêm input source: "thôi giúp tôi tắt cụ nó đi cho rồi, cái này làm cùi quá". Đã chọn ABC, gỡ
  `MacUtilsVietnamese.app` khỏi `~/Library/Input Methods` (cất trong scratchpad), đặt cách gõ về Bắt phím; phần Tiếng
  Việt của MacUtils đang tắt (owner tự tắt), gõ tiếng Việt bằng GoTiengViet. MacUtils vẫn chạy phím tắt cửa sổ.

## So khớp với Mkey (task-003i)

Đáp án: engine OpenKey trong Mkey (`mantrandev/Mkey` commit `5df97d5`, GPL-3.0) build thành công cụ chạy trên máy ở
`~/agent-tasks/mac-utils/task-003/mkey-parity/` (không vào repo, không vào app); áp kết quả của engine như `MKey.mm`.
Phía MacUtils: `VietParityTests` (sinh chuỗi phím, đọc đáp án, báo cáo). Chạy lại: `~/agent-tasks/mac-utils/task-003/mkey-parity/run.sh <tên>`.

Chuỗi thử: mọi âm tiết hợp lệ × 6 thanh × nhiều thứ tự phím, viết hoa chữ đầu, viết hoa hết, xoá chữ cuối rồi gõ lại,
21 câu thường ngày; Telex + VNI; hai bộ cài đặt (mặc định Mkey: dấu kiểu mới, không trả tiếng Anh; cài đặt của owner:
dấu kiểu cũ, trả tiếng Anh). Thêm 405 từ tiếng Anh / lập trình và 20.000 chuỗi ngẫu nhiên (Telex).

| Số | Đích | Đo | Nguồn |
| --- | --- | --- | --- |
| Chuỗi tiếng Việt khớp Mkey | ≥ 98% | 411.809 / 416.420 = 98,89% (vòng đầu 91,6% trên toàn bộ) | `report-r4.md` |
| Lệch: uơ cuối từ | mình đúng | 1.972 — "thuở, huơ" (Mkey ra "thưở, hươ"); gõ tiếp vẫn thành "ươ" (người) | |
| Lệch: dấu vần oao | mình đúng | 1.120 — "ngoáo" (Mkey "ngoaó") | |
| Lệch: uych | mình đúng | 860 — "huých, khuỵch" (Mkey không nhận) | |
| Lệch: d gõ sau thành đ | theo owner | 594 — `doidor` → "đổi" (Mkey chỉ nhận `dd` liền) | yêu cầu task-002 |
| Lệch khác | 0 chỗ mình sai | 46 từ tiếng Anh giữ nguyên + 19 `thuouw` → "thươu" (Mkey "thuơu") | |
| 25 từ thường gặp gõ nhiều cách (rượu, người, được, VIỆT NAM…) | 100% | 25 / 25 | |

Sửa engine sau so khớp:
- Siết vần như Mkey: "y" không có âm cuối (tým, týnh, tých → giữ phím), "uy" chỉ đi với nh / ch / t / p, không có "ưp",
  "qu" + u, "gi" + i. Bộ âm tiết hợp lệ còn 85.861 chuỗi (bớt 6.321 vần không có thật).
- Tắt "Giữ từ tiếng Anh": từ hết hợp lệ thì phím sau gõ nguyên văn thay vì đảo dấu ("window" trước ra "uindow");
  chữ w đầu từ trả về "w" như OpenKey ("we", "wl").
- Test chặn tái phát: `testOnlyRealRhymesTakeMarks`, thêm ca trong `testEnglishRestoreCanBeTurnedOff`.

## Rủi ro

- `IOHIDEventSystemClient` là SPI: Apple có thể đổi; giữ toàn bộ chỗ gọi trong một file, lỗi thì báo trên trang Chuột,
  không crash.
- Gán sự kiện cuộn cho đúng thiết bị khi có hai con trỏ (VXE + BT Keyboard) là phần khó nhất; nếu không tách được chắc
  chắn thì đảo chiều theo loại (chuột / trackpad) thay vì từng thiết bị.
- Mất khả năng merge từ upstream: từ đây LinearMouse sửa lỗi gì, MacUtils không nhận được.

## Chưa làm / để lại

(điền khi đóng task)
