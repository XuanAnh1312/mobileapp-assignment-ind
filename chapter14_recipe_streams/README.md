# Chapter 14 · Working With Streams

Demo Recipe Finder dựa trên Chapter 14 của Flutter Apprentice. App hiển thị món đã lưu và nguyên liệu, còn web flowchart minh họa dữ liệu đi từ thao tác lưu đến giao diện.

## Cách mở demo
Chỉ cần mở sẵn emu, sau đó mở RUN_DEMO.cmd.
## Cấu trúc

- `book_demo/` là project `final` gốc của Chapter 14 tại commit `eab864aa2aede9960caa7b2981249dfffb9fa7d0`.
- `book_demo_support/` chứa dữ liệu mẫu, mã kết nối app với backend và script chuẩn bị bản trình chiếu.
- `presentation_web/` chứa web flowchart và backend Node.js. Backend và SSE được bổ sung để trình bày luồng xử lý.
- `RUN_DEMO.cmd` mở app trên máy ảo Android cùng với web flowchart.

## Chạy demo trên máy đã có APK

Cần cài Node.js, Android SDK và mở sẵn máy ảo Android. Nhấp đúp `RUN_DEMO.cmd`. Khi web báo app đã kết nối, bấm **Bắt đầu lượt mới**. Trong app, vào **Recipes → All**, mở một món và bấm bookmark. Chọn **Bookmarks** để xem món đã lưu, chọn **Groceries** để xem nguyên liệu.

File chạy nhanh cần APK `book_demo_support/build/chapter14-book-flowchart.apk`. Khi nộp bản ZIP để chạy demo, giữ file APK tại đúng đường dẫn này. APK dành cho máy ảo Android x86-64. APK không được đưa lên Git theo cấu hình hiện tại, vì vậy người nhận repo cần build lại hoặc được cung cấp APK riêng.

## Build từ source

Bản sách dùng Flutter 3.16.9, JDK 17, Android SDK Platform 33 và Build Tools 30.0.3. Script build cần Android Gradle wrapper trong `book_demo/android/`. Các file `gradlew.bat` và `gradle/wrapper/gradle-wrapper.jar` hiện bị Git bỏ qua, nên cần chuẩn bị chúng trên máy nhận trước khi build. Từ thư mục dự án, khởi động backend ở chế độ app sách:

```powershell
$env:DEMO_MODE = 'book'
node presentation_web/server/server.mjs
```

Trong terminal khác, thay các đường dẫn SDK bằng đường dẫn trên máy, rồi chạy:

```powershell
./book_demo_support/run_offline.ps1 -Flutter 'D:/path/to/flutter-3.16.9/bin/flutter.bat' -JavaHome 'D:/path/to/jdk-17' -AndroidSdk 'D:/path/to/android-sdk' -Device emulator-5554 -FlowchartOrigin 'http://10.0.2.2:8788'
```

Script tạo bản sao trong thư mục tạm để thêm phần kết nối và dữ liệu trình chiếu. Danh mục gồm salad mẫu của sách, Chicken Pho và Chicken Pie. Ảnh được backend phục vụ tại máy demo.

## Các file chính

- `book_demo/lib/ui/recipes/recipe_details.dart` nhận thao tác bấm bookmark.
- `book_demo/lib/data/repositories/memory_repository.dart` cập nhật và phát danh sách qua Stream.
- `book_demo/lib/ui/bookmarks/bookmarks.dart` dùng `StreamBuilder` hiển thị món đã lưu.
- `book_demo/lib/ui/groceries/groceries.dart` dùng `listen()` và `setState()` để hiển thị nguyên liệu.
- `book_demo_support/flowchart_repository.dart` và `bookmark_repository.dart` kết nối app với backend trong bản trình chiếu.
- `presentation_web/server/server.mjs` là backend. `presentation_web/public/` chứa giao diện flowchart.

## Nguồn

- [Flutter Apprentice, 4th Edition — Chapter 14](https://assets.koenig.kodeco.com/books/flutter-apprentice/v4.0/chapters/14-working-with-streams)
- [Project final của Kodeco](https://github.com/kodecocodes/flta-materials/tree/eab864aa2aede9960caa7b2981249dfffb9fa7d0/14-working-with-streams/projects/final)
- [Flutter — StreamBuilder](https://api.flutter.dev/flutter/widgets/StreamBuilder-class.html)
- Ảnh món ăn dùng URL mẫu trong `book_demo/assets/recipes1.json` và `book_demo/assets/recipe_details.json`.
