# 彩球通

一个用于点选或输入彩票号码、生成可视图并自动对奖的 Flutter 应用。

当前支持：

- 双色球
- 大乐透

已实现功能：

- 交互点选号码并生成色球展示
- 手动输入号码并生成色球展示
- 单张票支持 1-5 组号码
- 历史记录默认保存，可命名、可手动删除
- 本地数据库缓存双色球和大乐透开奖记录
- 查询最新开奖结果
- 自动比对中奖情况，支持最新一期或指定期号
- 支持摄像头拍照 OCR（Windows / Android）并自动提取 1-5 组号码
- 支持粘贴 OCR 原始文本并自动提取 1-5 组号码
- 保留图片 OCR/票面识别扩展接口，后续可直接接入

## 运行环境

- Flutter SDK 已安装并可用
- Dart SDK 随 Flutter 一起安装
- Windows / Android / Web 均可运行

先确认 Flutter 环境正常：

```bash
flutter doctor
```

## 如何运行

在项目根目录执行：

```bash
flutter pub get
flutter run
```

如果你要指定设备：

```bash
flutter devices
flutter run -d windows
flutter run -d chrome
flutter run -d android
```

## Windows 本地运行

如果你主要在 Windows 桌面使用，直接执行：

```bash
flutter run -d windows
```

## 项目结构

- lib/main.dart: 主界面与应用入口
- lib/controllers/lottery_controller.dart: 页面状态与业务流转
- lib/services/lottery_api_service.dart: 开奖接口调用
- lib/services/ticket_parser.dart: 输入文本解析与 OCR 接口入口
- lib/services/ticket_recognizer.dart: OCR 预留接口
- lib/services/prize_checker.dart: 中奖规则判断
- lib/widgets/color_ball_row.dart: 色球展示组件

## 使用方式

1. 选择彩票类型：双色球或大乐透。
2. 直接点击球盘选号，这是默认方式。
3. 每完成一组号码后，点击“加入当前组”。
4. 单张票最多支持 5 组号码。
5. 你可以给当前票命名并保存为历史记录。
6. 可以对当前票或历史记录查询最新一期，也可以按指定期号查询。
7. 如果你已有现成号码，也可以展开“手动输入（可选）”直接批量导入。

输入示例：

```text
双色球: 01 03 08 15 22 30 + 12
大乐透: 02 11 19 27 34 + 03 10
```

程序会自动提取数字，因此也支持下面这种输入：

```text
01,03,08,15,22,30/12
02 11 19 27 34 03 10
```

## 开奖接口说明

当前默认接入：

- 双色球：福彩官方接口
- 大乐透：体彩官方接口

应用会把成功拉取到的开奖记录写入本地数据库，供后续按期号查询使用。

注意：

- 某些网络环境下，官方接口可能会触发风控或访问限制
- 如果接口不可访问，应用会提示调用失败，但不会崩溃
- 后续可以直接替换 lib/services/lottery_api_service.dart 中的接口实现

## OCR 扩展说明

当前版本已支持“粘贴 OCR 原始文本 -> 自动提取号码”。

当前版本也支持“打开摄像头拍照 -> OCR 识别 -> 自动提取号码”（Windows / Android）。

说明：

- 你可以先用任意 OCR 工具识别出文本，再粘贴进应用导入
- 也可以直接在应用里打开摄像头拍照识别
- 图片直读 OCR 与条码识别仍按方案分阶段接入

OCR 方案文档：

- docs/ocr_plan.md

后续如果要接入：

- 本地 OCR
- 云端 OCR
- 扫码识别
- 票面拍照解析

可以直接扩展：

- lib/services/ticket_recognizer.dart

## 检查与测试

静态检查：

```bash
flutter analyze
```

运行测试：

```bash
flutter test
```
