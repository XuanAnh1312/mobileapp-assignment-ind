# Chapter 14 · Working With Streams

Recipe Finder minh họa vòng đời một lần lưu công thức. Trong chế độ trình chiếu, app sách nhận snapshot mới qua SSE, cập nhật `MemoryRepository` và dùng `StreamBuilder` gốc để dựng Bookmarks. Trang web nhận dấu vết của chính lần thao tác đó.

| Thư mục | Nội dung |
| --- | --- |
| `book_demo/` | `14-working-with-streams/projects/final` của Kodeco tại commit `eab864aa2aede9960caa7b2981249dfffb9fa7d0`. |
| `book_demo_support/` | Launcher chạy app sách với dữ liệu mẫu, có chế độ nối flowchart. |
| `mobile_demo/` | Recipe Finder chạy trên Android với ảnh mẫu local. |
| `presentation_web/` | Flowchart HTML/CSS/JS và backend Node.js dùng bộ nhớ. |

### Lời nói khi demo

Chạy backend ở chế độ sách từ thư mục gốc.

```powershell
$env:DEMO_MODE = 'book'
node presentation_web/server/server.mjs
```

Trong terminal khác, chạy launcher với URL mà emulator dùng để đến backend.

```powershell
./book_demo_support/run_offline.ps1 -Flutter 'D:/path/to/flutter-3.16.9/bin/flutter.bat' -JavaHome 'D:/path/to/jdk-17' -AndroidSdk 'D:/avd-androi' -Device emulator-5554 -FlowchartOrigin 'http://10.0.2.2:8788'
```

APK của chế độ trình chiếu nằm tại `book_demo_support/build/chapter14-book-flowchart.apk`. Launcher chạy `MyApp` từ bản sao của app sách. App và backend dùng chung danh mục `presentation_catalog.json`, gồm salad mẫu của sách và hai công thức minh họa Chicken Pho, Chicken Pie. Mỗi công thức có chi tiết, nguyên liệu và ảnh riêng. Ảnh được phục vụ qua Node.js trên máy demo. Hai APK của app sách dùng cùng package `com.kodeco.recipe_finder`, nên lượt cài gần nhất quyết định chế độ đang chạy.

## Trình chiếu app mở rộng

Từ thư mục này, chạy backend và mở [flowchart](http://127.0.0.1:8787/).

```powershell
$env:DEMO_MODE = 'extension'
node presentation_web/server/server.mjs
```

Trong terminal thứ hai, chạy app trên Android Emulator. Thay ID thiết bị nếu kết quả `flutter devices` hiển thị ID khác.

```powershell
Set-Location mobile_demo
flutter pub get
flutter run -d emulator-5554
```

App mặc định truy cập host qua `http://10.0.2.2:8787`. Với Android kết nối USB, dùng `adb reverse tcp:8787 tcp:8787` và thêm `--dart-define=DEMO_ORIGIN=http://127.0.0.1:8787` vào lệnh `flutter run`.

1. Đặt emulator và flowchart cạnh nhau. Chờ cả hai báo đã kết nối.
2. Bấm **Lưu** ở Phở gà. Android mở tab **Bookmarks** và cập nhật khi stream nhận snapshot. Web hiện mã lượt và các bước đã ghi.
3. Bấm **Danh sách đã lưu thay đổi** để xem trước và sau thao tác. Bấm **Dart Stream phát dữ liệu** để xem bản Android xác nhận đã nhận. Bước **Bookmarks cập nhật** xuất hiện sau xác nhận từ khung hình Bookmarks trên Android.
4. Bấm **Phát chậm** để xem lại từng bước, hoặc chọn lượt cũ trong danh sách. Bấm **Bỏ lưu** trên Android để xem thay đổi tiếp theo.
5. **Bắt đầu lượt mới** đưa danh sách về rỗng để chạy lại. Backend giữ dữ liệu và tối đa 30 lượt theo dõi trong phiên hiện tại.

## Đối chiếu với sách

- Mở `book_demo/` để xem mã Chapter 14. Bố cục Android nằm ở `book_demo/lib/ui/main_screen.dart`, danh sách công thức ở `book_demo/lib/ui/recipes/recipe_list.dart` và chi tiết món ở `book_demo/lib/ui/recipes/recipe_details.dart`.
- Hai APK cùng có tên **Recipe Finder** trên Android. Để mở đúng app sách trên emulator, chạy `adb -s emulator-5554 shell am start -n com.kodeco.recipe_finder/.MainActivity`. Màn Recipes của sách có thanh **All | Bookmarks** và hai tab dưới cùng **Recipes | Groceries**. Bản trình chiếu dùng package `com.example.recipe_streams_mobile`.
- Ảnh trong chương đi theo luồng tìm `pasta`, lưu **Pasta With Tuna**, rồi mở **Groceries**. Launcher offline dùng `MockService` của sách. Service này trả kết quả mẫu theo bộ dữ liệu có sẵn và trả cùng một món **Quinoa Kale Tomato Corn Salad** cho mọi lần mở chi tiết. Vì vậy tên, ảnh món và nguyên liệu trong APK offline khác ảnh sách. [Ảnh minh họa và thao tác trong Chapter 14](https://assets.koenig.kodeco.com/books/flutter-apprentice/v4.0/chapters/14-working-with-streams)
- Ảnh **All** và **Bookmarks** trong chương có nền trắng và banner có lề. Project `final` khi chạy trên Android hiện nền xanh nhạt theo `book_demo/lib/ui/theme/theme.dart` và banner sát mép theo `book_demo/lib/ui/recipes/recipe_list.dart`. Launcher dùng chế độ toàn màn hình của bản sách.
- Trong `book_demo/lib/data/repositories/memory_repository.dart`, tìm `StreamController`, `asBroadcastStream()`, `sink.add()` và `close()`.
- Trong `book_demo/lib/ui/bookmarks/bookmarks.dart`, tìm `watchAllRecipes()` và `StreamBuilder`. Tìm `watchAllIngredients()` để chỉ luồng danh sách mua sắm.
- Bản sách dùng Flutter 3.16.9 và cấu hình Spoonacular trong `book_demo/lib/network/spoonacular_service.dart`. Bản thuyết trình dùng dữ liệu và ảnh đã tải sẵn.
- Trong `mobile_demo/lib/bookmark_repository.dart`, tìm `_receive` và `_updates.sink.add(next)`. Trong `mobile_demo/lib/main.dart`, tìm `StreamBuilder<BookmarkSnapshot>`.
- Backend phát snapshot tại `GET /api/events`. Web đọc lịch sử và bước mới tại `GET /api/traces`. Mobile cập nhật bookmark qua `PUT /api/bookmarks/:recipeId` và gửi xác nhận stream/render qua `POST /api/traces/:traceId`.

Để chạy bản sách bằng dữ liệu mẫu trên Android, dùng Flutter 3.16.9, JDK 17, Android SDK Platform 33 và Build Tools 30.0.3. Launcher tạo bản sao Android trong thư mục tạm, dùng `MockService` có sẵn trong chương và chạy giao diện `MyApp` của sách. [Phiên bản Android Build Tools](https://developer.android.com/build/releases/agp-7-1-0-release-notes#compatibility)

APK đã build cho emulator x86-64 nằm ở `book_demo_support/build/chapter14-book-demo.apk`. Trong app bản sách, tìm `chicken`, mở một món, bấm biểu tượng bookmark rồi xem **Bookmarks** và **Groceries**.

```powershell
./book_demo_support/run_offline.ps1 -Flutter 'D:/path/to/flutter-3.16.9/bin/flutter.bat' -JavaHome 'D:/path/to/jdk-17' -AndroidSdk 'D:/avd-androi' -Device emulator-5554
```

## Nguồn

- [Flutter Apprentice, 4th Edition — Chapter 14](https://assets.koenig.kodeco.com/books/flutter-apprentice/v4.0/chapters/14-working-with-streams)
- [Project final của Kodeco ở commit đã dùng](https://github.com/kodecocodes/flta-materials/tree/eab864aa2aede9960caa7b2981249dfffb9fa7d0/14-working-with-streams/projects/final)
- [Flutter — StreamBuilder](https://api.flutter.dev/flutter/widgets/StreamBuilder-class.html)
- Ba ảnh trong mobile demo dùng URL mẫu trong `book_demo/assets/recipes1.json` theo ID 296687, 737543 và 583898.
- Ảnh salad cho bản trình chiếu lấy từ URL trong `book_demo/assets/recipe_details.json`. [Ảnh Quinoa Kale Tomato Corn Salad](https://spoonacular.com/recipeImages/1009573-556x370.jpg)
