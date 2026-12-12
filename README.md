# Bullet Journal · 1.1

一个从空白 Flutter 工程开始写的 Android 中文子弹笔记应用。这里是独立的 `studio/folia` 分支，应用包名为 `app.bulletjournal.folia`。

[下载 Android 通用 APK 和查看截图](https://github.com/WE1369/jotsy/releases/tag/folia-v1.1.0) · [检查文件完整性](https://raw.githubusercontent.com/WE1369/jotsy/downloads/1.1.0/SHA256SUMS.txt)

![日志的明暗主题，使用示例数据](https://raw.githubusercontent.com/WE1369/jotsy/downloads/1.1.0/Bullet-Journal-1.1.0-day-night.png)

日志页用大号日期定位当天。右侧的月度刻度从正上方开始，顺时针一格代表一天。写过内容的日期会点亮，同一天写多条只计一天。点刻度可直接打开月历。

## 从第一条记录开始

- 点「＋」新建。用方框记任务，圆圈记事件，短横线记笔记。「保存并继续」可在同一日期连续录入。
- 点方框完成任务，再点可恢复。点文字编辑，长按条目可以收藏、复制、删除，或把未完成的任务迁移到另一天。原日期会留下去向，点箭头即可跳转。
- 左右滑动页头切换周，滑动列表切换日期。点页头大号日期可跳转。点日志标题右侧的筛选图标可以只看待办或拖动排序。
- 在「月历」选一天，再点「＋」为那天安排计划。再次点同一天打开它的日志。
- 在「习惯」创建自己的打卡项目，点格子打卡，点名字查看月度记录和连续天数。
- 写下 `#旅行` 等标签，再从「索引」按主题回看。这里也收集星标、待办、未来计划和已完成的任务。

## 数据与兼容性

支持 Android 7.0 及以上的 ARM、ARM64 和 x86_64 设备。发布包无需网络权限。安装后没有示例数据，也不用注册账号。

本机数据写入应用私有目录，保留上次成功写入的副本。设置里可以通过系统文件选择器导出和恢复本应用的 JSON 备份。备份为明文，限制为 25 MiB，请妥善保管。恢复会替换现有内容，操作前建议先导出本机数据。卸载前请务必另存备份。

1.0.0 独立版可以直接升级。建议先导出备份，再安装新版。

本应用可与仓库中较早的 0.x 版本并存。数据彼此独立，旧版 ZIP 与此处的 JSON 格式不兼容，请保留旧应用和原备份。

## 构建与测试

使用 Flutter 3.47.5、Dart 3.13.4、JDK 21、Android SDK 36。Flutter 会在需要时生成本地构建文件。开发调试可使用以下命令。

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

生成自己的发布包时，在 `android/leaf-key.properties` 中配置 `storeFile`（密钥库绝对路径）、`storePassword`、`keyAlias` 与 `keyPassword`。此文件和签名密钥应留在本机并安全备份。不同签名的包无法相互覆盖安装。

```sh
flutter build apk --release --target-platform android-arm,android-arm64,android-x64
```

## 源码和素材

应用发布遵循 [GPLv3](LICENSE)。应用图标、页头标志和月度刻度采用同一组放射线图形。标题使用 [Fraunces](assets/fonts/OFL-Fraunces.txt) 和 [Noto Serif SC](assets/fonts/OFL-Noto.txt) 的界面用字子集，正文跟随设备字体。可使用 fontTools 运行 `python tool/subset_font.py /path/to/NotoSerifSC.ttf` 更新字形。图标使用 [Lucide](https://lucide.dev/license) 及 Material Icons。
