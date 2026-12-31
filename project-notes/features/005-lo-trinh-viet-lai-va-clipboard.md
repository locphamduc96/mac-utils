# task-005 — Lộ trình viết lại MacUtils: tech stack, thứ tự làm, thêm Clipboard

**Status:** Abandoned — owner 2026-11-29 dừng repo này, viết app mới ở `mac-utils-remake` (spec-001 trong `workspace-mac-utils/project-notes/03-specs/`) (trước đó: In Review) · **Date:** 2026-11-29 · **Nguồn:** chat với owner

Owner (2026-11-29): "tiến hành lên plan viết lại mac utils, chọn techstack cho tôi luôn đi", sau khi hỏi có nên gộp
ClipShelf (tool clipboard, fork Maccy ở `/Volumes/SSD/tool-clipboard`) vào MacUtils.

Note này không thay [task-003](003-viet-lai-toan-bo.md) và [task-004](004-bo-go-giong-gotiengviet.md). Hai plan đó đã
duyệt, vẫn là nơi giữ chi tiết và trạng thái từng task. Note này làm ba việc: chốt tech stack, xếp thứ tự các phần còn
lại, thêm phần Clipboard.

## Hiện trạng (đo 2026-11-29)

| Phần | Số |
| --- | --- |
| Code mới đã viết | `App/` 3.094 dòng, `Packages/MacUtilsKit/Sources` 1.995 dòng, test 944 dòng; 0 thư viện ngoài |
| Code LinearMouse còn nằm trong repo | `LinearMouse/` 46.987 dòng, `Modules/` 5.554 dòng |
| task-003 | 003b, 003i Done; 003a In Progress; 003c–003h Not Started. Phần chuột trong app mới chỉ có 71 dòng khung |
| task-004 | Thiết kế duyệt 2026-11-26; 004a–004d Not Started |
| App đang chạy trên máy (`footprint`) | Rectangle 22 MB, Scroll Reverser 14 MB, GoTiengViet 17 MB, ClipShelf 57 MB: cộng 110 MB |
| MacUtils 0.2, LinearMouse | Có cài trong `/Applications` nhưng không chạy |

## Mục tiêu

Một app MacUtils tự viết thay cả năm app: Rectangle, Scroll Reverser, LinearMouse, GoTiengViet, ClipShelf. Làm theo
từng giai đoạn, xong giai đoạn nào thì tắt được app tương ứng ngay, không phải chờ hết lộ trình.

## Phạm vi

- Trong: chốt tech stack; thứ tự các task còn lại của task-003 và task-004; module Clipboard mới (task-005a–d).
- Ngoài: đổi nội dung đã duyệt của task-003 / task-004; sửa ClipShelf (repo riêng, owner đang chỉnh UI ở đó); nhập lịch
  sử clipboard từ ClipShelf sang; đồng bộ clipboard giữa các máy.

## Tech stack

Giữ stack đã dùng cho 5.000 dòng đã viết, thêm phần lưu trữ cho Clipboard.

| Tầng | Chọn | Vì sao |
| --- | --- | --- |
| Ngôn ngữ | Swift 6 (strict concurrency, MainActor mặc định); máy đang có Swift 6.4.2 | Mọi API cần dùng là C / Objective-C của Apple, Swift gọi thẳng không qua binding |
| Giao diện | SwiftUI; AppKit ở chỗ SwiftUI không tới (popup `NSPanel`, biểu tượng thanh menu) | Liquid Glass của macOS 26, đúng vẻ "bóng bẩy" owner muốn |
| Lõi | SwiftPM `Packages/MacUtilsKit`: logic thuần, tách khỏi giao diện (`VietTyping` chỉ dùng Foundation) | `swift test` chạy không cần Xcode; bộ 85.861 chuỗi phím đang nằm ở đây |
| Bắt phím, cuộn | `CGEventTap` | Cách GoTiengViet, Scroll Reverser, LinearMouse đều dùng |
| Cửa sổ | Accessibility (`AXUIElement`), phím tắt toàn cục bằng Carbon `RegisterEventHotKey` | Đã chạy ở bản 0.2 |
| Chuột | `IOHIDManager`, `IOHIDEventSystemClient` (SPI, gom trong một file) | Chi tiết ở task-003 |
| Clipboard | `NSPasteboard` (theo dõi `changeCount`), ImageIO làm thumbnail, dán bằng `CGEvent` ⌘V | Dùng lại quyền Accessibility và phím tắt toàn cục app đã có |
| Lưu cài đặt | `UserDefaults` + `Codable` (wrapper tự viết, đã có) | Giữ khoá cũ của bản 0.1 |
| Lưu lịch sử clipboard | SQLite có sẵn trong macOS (`import SQLite3`) cho chữ và chỉ mục; ảnh là file riêng | Không thư viện ngoài; ghi từng mục, không nạp cả lịch sử vào RAM |
| Mở cùng máy | `SMAppService` | Đã có |
| Ngôn ngữ giao diện | String Catalog, Việt + Anh | Quyết định 4 của task-003 |
| Test | XCTest (6 file đang có) + bộ đo với app thật cho bộ gõ (task-004) | — |
| Build, ký | `xcodebuild`; cài bằng `Scripts/install-macutils`, ký "MacUtils Local Signing" | Chữ ký ổn định nên quyền Accessibility được giữ qua các lần build |
| macOS tối thiểu | 26 | Quyết định 1 của task-003 |
| Thư viện ngoài | Không | Mục tiêu của task-003 |
| Trang duyệt UI | SvelteKit + pnpm (`project-notes/06-reports/ui-review/`) | Đã có |

Đã bỏ:
- **Rust toàn bộ** (objc2, Tauri, egui): mất giao diện native và Liquid Glass; Accessibility, IOHID, event tap,
  pasteboard đều phải gọi qua binding `unsafe`; bỏ 5.000 dòng Swift và bộ test bộ gõ đã khớp Mkey 98,89 %.
- **Rust làm lõi, Swift làm giao diện:** hai toolchain và một lớp FFI ở giữa. App không có phần tính toán nặng (mỗi
  phím, mỗi nấc cuộn xử lý một lần), và RAM không giảm: sàn RAM của app thanh menu là AppKit chứ không phải ngôn ngữ.
  Đo trên máy: Scroll Reverser (Objective-C) 14 MB, GoTiengViet (Objective-C) 17 MB, Rectangle (Swift) 22 MB.
- **Chép code Maccy / ClipShelf vào:** kéo theo Defaults, KeyboardShortcuts, Sauce, Settings và SwiftData, ngược mục
  tiêu "không thư viện ngoài".
- **SwiftData cho lịch sử clipboard:** ClipShelf dùng nó và đang ở 57 MB; SQLite gọi thẳng nhẹ hơn và tự kiểm soát
  được lúc nào nạp gì.

## Thứ tự làm

| GĐ | Nội dung | Tắt được app | Chi tiết ở | Ngày công |
| --- | --- | --- | --- | --- |
| 1 | Cửa sổ: bật / tắt từng bố cục, đổi phím trong app, bấm lại trả kích thước cũ | Rectangle | task-003a (phần còn lại), task-003e (nửa cửa sổ) | 1,5 |
| 2 | Chuột + cuộn: thiết bị HID, tốc độ con trỏ, đảo chiều, tốc độ / gia tốc cuộn, cuộn mượt, nút 4 / 5 | Scroll Reverser, LinearMouse | task-003c, task-003d, task-003e (nửa nút chuột) | 4,5 |
| 3 | Clipboard: module mới theo UX owner đã chốt trên ClipShelf | ClipShelf | task-005a–d (bên dưới) | 3 |
| 4 | Bộ gõ gõ giống GoTiengViet | GoTiengViet | task-004a–d | 3,5 |
| 5 | Giao diện thật đủ trang, gỡ LinearMouse khỏi repo, Release | — | task-003f, task-003g, task-003h | 3 |

Tổng khoảng 15,5 ngày công.

- Mỗi giai đoạn tự khép kín: test, chạy thật, Codex review, cài Release, owner dùng thật ít nhất một ngày rồi mới tắt app
  cũ. Review không dồn hết về task-003h.
- Trang cài đặt của phần nào được nối dữ liệu thật ngay trong giai đoạn đó (design đã duyệt ở task-003b); giai đoạn 5
  chỉ còn rà cả bộ, hai ngôn ngữ, chụp ảnh.
- Giai đoạn 3 chỉ bắt đầu khi owner đã chỉnh xong UI ClipShelf: ClipShelf là bản mẫu để thử UX, MacUtils viết lại đúng
  UX đã chốt.
- Bộ gõ để sau cùng vì GoTiengViet đang dùng tốt, và đây là phần rủi ro nhất (bộ đo chiếm bàn phím vài phút mỗi lượt).
- Nhánh: tiếp tục `feature/viet-lai-toan-bo`; mỗi giai đoạn một nhánh con, merge `--no-ff` về đó.

## Clipboard (giai đoạn 3)

Hành vi lấy từ ClipShelf bản owner nghiệm thu: phím tắt mở popup ngay tại ô đang gõ; hai tab Prompt (tiêu đề + 2 dòng
xem trước) và Ảnh (lưới thumbnail); rê chuột lên tab để đổi tab, rê lên mục để xem toàn văn hoặc ảnh to, hai độ trễ
chỉnh riêng; Enter dán thẳng. Code viết mới, không lấy file nào của Maccy.

- `ClipboardCore` (trong `MacUtilsKit`, chỉ Foundation + SQLite): mục clipboard (chữ, ảnh, file), phân loại Prompt / Ảnh,
  gộp mục trùng nội dung, giới hạn số mục và tuổi, tiêu đề + đoạn xem trước, tìm kiếm, ghim, kho SQLite + thư mục ảnh.
- `App/Clipboard/`: theo dõi `NSPasteboard`; bỏ qua mục đánh dấu `org.nspasteboard.ConcealedType` /
  `TransientType` (trình quản lý mật khẩu); popup `NSPanel` không lấy focus của app đang gõ; dán bằng ⌘V giả.
- Dữ liệu ở `~/Library/Application Support/MacUtils/Clipboard/`, thư mục quyền 0700.

| Task | Nội dung | Kiểm tra | Ngày công | Status |
| --- | --- | --- | --- | --- |
| task-005a | `ClipboardCore`: mô hình mục, phân loại, gộp trùng, giới hạn, tiêu đề / xem trước, tìm kiếm, ghim, kho SQLite + file ảnh | `swift test`: test cho từng luật, mở lại kho sau khi đóng vẫn đủ dữ liệu | 1 | Not Started |
| task-005b | App: theo dõi pasteboard, phím tắt ⇧⌘C, popup hai tab, phím mũi tên / Tab, rê chuột đổi tab và xem trước, Enter dán | `xcodebuild test`; smoke với app thật: copy 3 chữ + 2 ảnh, mở popup, chọn, kiểm tra chữ dán ra | 1,5 | Not Started |
| task-005c | Trang cài đặt Clipboard (bật / tắt, phím tắt, hai độ trễ, số mục giữ, xoá lịch sử), mục trên thanh menu, chữ Việt + Anh | `Scripts/check-strings`; ảnh trang cài đặt sáng / tối | 0,25 | Not Started |
| task-005d | Cài Release, đo RAM, Codex review, owner dùng thật vài ngày rồi tắt ClipShelf | `footprint`; review sạch P1; owner xác nhận | 0,25 | Not Started |

File được sửa (giai đoạn 3):
- `Packages/MacUtilsKit/Package.swift`, `Sources/ClipboardCore/` (mới), `Tests/ClipboardCoreTests/` (mới).
- `App/Clipboard/` (mới), `App/UI/ClipboardPage.swift` (mới).
- `App/UI/SettingsView.swift`, `MenuBarMenu.swift`, `OverviewPage.swift`, `DesignRenderer.swift`, `App/AppModel.swift`,
  `App/MacUtilsApp.swift`, `App/Window/GlobalHotKeys.swift`, `App/Localizable.xcstrings`.

Lệnh nghiệm thu:
```bash
cd Packages/MacUtilsKit && swift test
xcodebuild test -project MacUtils.xcodeproj -scheme MacUtils -derivedDataPath build/DerivedData \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM=
./Scripts/install-macutils
footprint -p "$(pgrep -x MacUtils)"
```

## Tham chiếu ClipShelf

ClipShelf được link vào workspace ở `../workspace-mac-utils/tool-clipboard/` (trỏ tới `/Volumes/SSD/tool-clipboard`,
chỉ đọc; quy tắc ở `AGENTS.md` của workspace). Đường dẫn `tool-clipboard/…` bên dưới tính từ gốc workspace. Nhánh
`feature/clipshelf`; ngày 2026-11-29 thay đổi còn nằm ở working tree, chưa commit.

Đọc theo thứ tự:

| Đọc | Để biết |
| --- | --- |
| `tool-clipboard/project-notes/03-specs/2026-11-29-popup-hai-khu.md` | Mục tiêu, phạm vi, các quyết định của owner về popup hai tab |
| `tool-clipboard/project-notes/02-features/clipshelf/plan.md` | Trạng thái task, mục "PO cần xem": những gì owner còn phải chốt |
| `.../clipshelf/task-002-popup-hai-khu.md`, `task-003-hover.md` | Số đo, kết quả smoke, lỗi Codex đã tìm ra (đừng lặp lại) |
| `tool-clipboard/Maccy/HistorySection.swift` | Phân loại Prompt / Ảnh; `PromptPreview` tách tiêu đề và đoạn xem trước |
| `tool-clipboard/Maccy/Views/SectionPickerView.swift` | Rê chuột đổi tab có độ trễ; không đổi khi popup vừa mở dưới con trỏ đứng yên |
| `tool-clipboard/Maccy/Views/ImageGridView.swift` | Lưới thumbnail, ô đang chọn, huy hiệu ghim và phím tắt |
| `tool-clipboard/Maccy/Observables/NavigationManager.swift` | Phím mũi tên trong lưới, rê chuột lên mục để mở xem trước |
| `tool-clipboard/Maccy/Observables/HistoryItemDecorator.swift` | Thumbnail bằng ImageIO, không giữ ảnh gốc trong RAM |
| `tool-clipboard/Maccy/Views/PreviewItemView.swift` | Dòng tóm tắt cho prompt dài |
| `tool-clipboard/MaccyTests/ClipShelfTests.swift` | 13 ca test hành vi, dùng làm danh sách ca cho `ClipboardCoreTests` |
| `tool-clipboard/Maccy/Clipboard.swift`, `FloatingPanel.swift` (code gốc của Maccy) | Cơ chế theo dõi `changeCount`, dán, popup nổi. Chỉ để hiểu cơ chế, không chép |

Con số đang dùng ở ClipShelf (owner có thể còn chỉnh, xem lại trước khi làm giai đoạn 3):

| Thông số | Giá trị | Nguồn |
| --- | --- | --- |
| Phím mở popup | ⇧⌘C | `Extensions/KeyboardShortcuts.Name+Shortcuts.swift` |
| Trễ đổi tab khi rê chuột | 120 ms, chỉnh 0–2000 | `tabHoverDelay` |
| Trễ xem trước khi rê lên mục | 300 ms | `previewDelay` |
| Lưới ảnh | 3 cột, thumbnail tối đa 320 px | `HistorySection.gridColumns`, `gridThumbnailMaxPixelSize` |
| Dòng prompt | tiêu đề 1 dòng (tối đa 200 ký tự) + 2 dòng xem trước (tối đa 400 ký tự) | `PromptPreview` |
| Prompt dài có dòng tóm tắt | trên 600 ký tự | `PreviewItemView.summaryThreshold` |
| Tab lúc mở popup | tab của mục copy gần nhất | `History.mostRecentSection` |

Trong ClipShelf, các file `HistorySection.swift`, `SectionPickerView.swift`, `ImageGridView.swift`, `ClipShelfTests.swift`
là code viết riêng cho owner, chuyển ý sang MacUtils được. Phần còn lại là code Maccy (MIT), chỉ tham khảo hành vi.

## Thế nào là xong

| Số | Đích | Đo | Nguồn |
| --- | --- | --- | --- |
| App bên ngoài còn phải chạy | 0 | Hôm nay 4: Rectangle, Scroll Reverser, GoTiengViet, ClipShelf | `pgrep` |
| RAM MacUtils, mọi tính năng bật, 200 mục clipboard, không mở cửa sổ | ≤ 60 MB | Hôm nay 4 app cộng 110 MB | `footprint` |
| Thư viện ngoài | 0 | 0 ở app mới | `Package.swift`, `MacUtils.xcodeproj` |
| Code LinearMouse trong repo | 0 dòng | 52.541 dòng | `grep -ri linearmouse` |
| Test | 0 lỗi | | `swift test`, `xcodebuild test` |
| Mỗi giai đoạn | Owner dùng thật ≥ 1 ngày rồi mới tắt app cũ | | owner |

## Câu hỏi PO

| # | Câu | a | b | c | Khuyến nghị |
| --- | --- | --- | --- | --- | --- |
| 1 | Thứ tự làm | Cửa sổ → Chuột + cuộn → Clipboard → Bộ gõ → Giao diện + dọn repo | Bộ gõ trước, rồi như a | Clipboard trước, rồi như a | a: cửa sổ gần xong nhất, bộ gõ rủi ro nhất mà GoTiengViet đang dùng tốt |
| 2 | Clipboard | Module mới trong MacUtils; ClipShelf là bản mẫu UX, tắt khi module đạt | Giữ ClipShelf là app riêng mãi, MacUtils không có clipboard | — | a |
| 3 | MacUtils 0.2 đang không chạy, máy dùng lại Rectangle | Chỉ là chưa mở lại, phím cửa sổ của 0.2 dùng ổn | Phím cửa sổ của 0.2 có chỗ chưa ổn (owner kể lại khi vào giai đoạn 1) | — | Cần owner trả lời, quyết định phạm vi giai đoạn 1 |

## Rủi ro và chưa biết

- Một app gánh hết: app crash là mất cả bộ gõ. Mỗi phần có công tắc riêng và khởi động độc lập; giải mã ảnh clipboard
  chạy ngoài luồng chính; giai đoạn 5 thêm tự mở lại sau crash.
- MacUtils không chạy trong sandbox (cần event tap), nên lịch sử clipboard kém ClipShelf một lớp bảo vệ. Bù lại: bỏ qua
  mục của trình quản lý mật khẩu, thư mục dữ liệu chỉ owner đọc được.
- UX clipboard chưa chốt: owner mới bắt đầu thử ClipShelf hôm nay.
- Chưa biết vì sao MacUtils 0.2 không chạy (câu hỏi 3).
- Rủi ro chuột (SPI, gán sự kiện cuộn cho đúng thiết bị) và bộ gõ đã ghi ở task-003, task-004.

## PO cần xem

- Giữ Swift, không chuyển Rust: lý do và số đo ở mục Tech stack.
- Lịch sử clipboard lưu bằng SQLite có sẵn của macOS, không dùng SwiftData.
- Không nhập lịch sử từ ClipShelf sang MacUtils.
- Đích RAM ≤ 60 MB cho cả app là con số tôi đặt, chưa có bản đo nào của MacUtils đủ tính năng.
- Mỗi giai đoạn có Codex review riêng.
- task-003 và task-004 không bị sửa; note 004 vẫn chưa commit.
