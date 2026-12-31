# MacUtils: hướng dẫn cho agent

App thanh menu gộp các tiện ích Mac của owner (cửa sổ, chuột, cuộn, bộ gõ tiếng Việt, sắp có clipboard), chỉ chạy trên
máy owner. Bắt đầu là fork của LinearMouse; từ 2026-11-12 đang viết lại toàn bộ bằng code tự viết (task-003).

`origin` = `locphamduc96/mac-utils` (public, GitHub Actions đã tắt vì workflow upstream cần secret ký của LinearMouse). Repo này commit bằng tài khoản cá nhân `locphamduc96 <locphamduc96@gmail.com>` (`git config` riêng repo).
Remote `upstream` = `linearmouse/linearmouse` còn giữ tới task-003g; không merge từ đó nữa, không mở PR / issue lên đó.

## Trạng thái: bản cũ, chỉ để tham chiếu

Ngày 2026-11-29 owner dừng repo này ("tạo workspace mới, viết app mới luôn, app cũ tôi thấy làm hơi hổ lốn"). App MacUtils
mới viết lại từ đầu ở `../mac-utils-remake`; thiết kế và notes ở `../workspace-mac-utils/project-notes/` (spec-001).

- Không phát triển tiếp ở đây. Repo này được link vào workspace để đọc: hành vi, cơ chế macOS đã tìm hiểu, bộ test engine
  gõ làm đáp án.
- Plan `003-viet-lai-toan-bo.md`, `004-bo-go-giong-gotiengviet.md`, `005-lo-trinh-viet-lai-va-clipboard.md` trong
  `project-notes/features/` đã dừng (Status `Abandoned`); nội dung còn giá trị tham khảo.
- Nhánh đang đứng: `feature/viet-lai-toan-bo`, chưa merge vào `main`.

## Bố cục

Bản viết lại dở trong repo này (bản 0.2 đang cài ở `/Applications/MacUtils.app`), không phải app mới ở `mac-utils-remake`:

- `MacUtils.xcodeproj`: synchronized folder `App/` và `MacUtilsTests/` (file mới tự vào target), Swift 6, MainActor mặc
  định, không thư viện ngoài. Phiên bản, bundle id (`com.rhodo.MacUtils`), macOS tối thiểu ở `Configs/MacUtils.xcconfig`.
- `App/`: SwiftUI + AppKit.
  - `UI/`: cửa sổ cài đặt, menu trên thanh menu, cửa sổ xin quyền; `DesignRenderer` chụp ảnh design (chỉ bản Debug).
  - `Window/`: `WindowMover` qua Accessibility, `GlobalHotKeys` qua Carbon.
  - `Vietnamese/`: bắt phím bằng event tap (`VietnameseInput`), chèn chữ (`VietnameseInjector`).
  - `Mouse/`: mới có khung (task-003c, 003d chưa làm). `Core/`: quyền Accessibility, cài đặt chung.
  - `Localizable.xcstrings`: chữ giao diện Việt + Anh.
- `Packages/MacUtilsKit/` (SwiftPM, macOS 26), logic thuần, test không cần Xcode:
  - `VietTyping`: engine gõ, chỉ Foundation (`VietSyllable`, `VietWord`, `VietTypingEngine`, `VietCodeTable`).
    `VietTypingEngineTests` sinh mọi âm tiết hợp lệ × 6 thanh × nhiều thứ tự phím (85.861 chuỗi); sửa luật âm tiết thì
    chạy lại.
  - `MacUtilsCore`: bố cục cửa sổ, `KeyCombo`, giá trị cài đặt (tiếng Việt, cửa sổ, chuột).
- `InputMethod/`, `App/Vietnamese/VietnameseInputSource.swift`, `Scripts/install-input-method`: input source "MacUtils
  Tiếng Việt". Owner đã quyết bỏ (task-004, quyết định 2); xoá ở task-004c, không phát triển thêm.
- `project-notes/features/`: plan, task, kết quả (tiếng Việt). `project-notes/06-reports/`: ảnh và trang duyệt UI, không
  commit (khai trong `.git/info/exclude`).

Code cũ trên nền LinearMouse, không sửa nữa, xoá ở task-003g: `LinearMouse.xcodeproj`, `LinearMouse/`, `Modules/`,
`LinearMouseUnitTests/`, `Documentation/`. `README.md` còn tả bản cũ, cũng viết lại ở task-003g.

## Lệnh

```bash
# Test lõi
cd Packages/MacUtilsKit && swift test

# Build Debug + test app (ký ad-hoc)
xcodebuild test -project MacUtils.xcodeproj -scheme MacUtils -derivedDataPath build/DerivedData \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM=

# Cài bản Release vào /Applications; ký "MacUtils Local Signing" nên quyền Accessibility được giữ
./Scripts/install-macutils

# Chữ giao diện còn thiếu bản tiếng Việt (đọc kết quả của lần build Debug gần nhất)
./Scripts/check-strings --derived-data build/DerivedData

# Chụp ảnh design các trang bằng bản Debug
build/DerivedData/Build/Products/Debug/MacUtils.app/Contents/MacOS/MacUtils -renderDesign /abs/dir -AppleLanguages '(vi)'
```

Lần chạy test đầu sau khi build sạch đôi khi báo "test runner hung", chạy lại là qua. Nếu lần nào cũng treo, xem
`DevToolsSecurity -status`: ngày 2026-11-29 máy đang tắt Developer Tools Access (ClipShelf treo test vì vậy); owner bật
bằng `sudo DevToolsSecurity -enable`.

## Workspace và project tham chiếu

Phiên làm việc mở ở `../workspace-mac-utils/` (thư mục symlink, không phải repo git). Ở đó project chính là
`mac-utils-remake`; repo này và ClipShelf (`tool-clipboard/`) là tham chiếu chỉ đọc. Danh sách tham chiếu và quy tắc đọc
nằm trong `AGENTS.md` của workspace.

- Danh sách file ClipShelf nên đọc: mục "Tham chiếu ClipShelf" của `project-notes/features/005-…` trong repo này.

## Quy tắc

- Không thêm thư viện ngoài. Logic thuần đặt trong `MacUtilsKit` kèm test; `App/` chỉ nối logic đó với macOS và giao diện.
- macOS tối thiểu 26 (quyết định 1 của task-003).
- Chữ giao diện phải có cả Việt và Anh.
- Nhánh con của `feature/viet-lai-toan-bo` merge về bằng `git merge --no-ff`.
- Commit message chỉ mô tả thay đổi code, không ghi attribution AI.
