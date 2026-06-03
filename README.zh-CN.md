# BiTodo

![BiTodo 预览](docs/images/bitodo-preview.png)

BiTodo 是一个轻量 macOS 菜单栏待办工具，适合只想把当前几件事放在眼前的人。

它提供菜单栏入口、下拉待办面板、可选的屏幕顶部常驻任务条，并把任务保存为本地 Markdown 文件。

## 功能

- 菜单栏 SwiftUI 小面板。
- 添加、重命名、完成、恢复、删除、拖拽排序任务。
- 可选常驻任务条，把当前待办固定在屏幕顶部。
- 本地 Markdown 存储：`~/Documents/BiTodo/tasks.md`。
- 支持登录时自动启动。
- 不需要账号、同步服务、分析埋点或网络连接。

## 构建

用 Xcode 打开 `BiTodo.xcodeproj`，运行 `BiTodo` scheme。

命令行构建：

```bash
xcodebuild \
  -project BiTodo.xcodeproj \
  -scheme BiTodo \
  -configuration Release \
  CODE_SIGNING_ALLOWED=NO \
  build
```

如果你使用 XcodeGen：

```bash
xcodegen generate
```

## 许可证

MIT License。详见 [LICENSE](LICENSE)。
