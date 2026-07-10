# 暑假日程打卡 Mac 应用

一个本地运行的 SwiftUI macOS 应用，用来管理两个孩子的暑假日程、每日打卡、评分、完成情况查看和数据导出。

## 功能

- 日程管理：新建、编辑、删除、启用/停用日程
- 宝宝管理：新建、编辑、删除宝宝
- 专属日程：每个日程可设置为所有宝宝通用，或只属于某一个宝宝
- 每日打卡：按日期分别给两个孩子勾选完成项
- 每日评分：根据每项分值自动计算完成百分比和等级
- 完成情况：按孩子查看历史每日完成记录
- 本地存储：数据保存到当前用户的 Application Support 目录
- 导出：导出 JSON 原始数据，同时生成 CSV 打卡汇总

## 运行

```bash
swift run
```

## 打包为 Mac 应用

```bash
./package_app.sh
```

打包后应用在：

```text
build/SummerSchedule.app
```

## 本地数据位置

```text
~/Library/Application Support/SummerSchedule/data.json
```

## 后续扩展建议

当前代码把模型、存储、界面分开组织。后期如果新增服务端或手机端，可以优先扩展 `AppDataRepository`：

- Mac 本地版继续使用 `LocalJSONRepository`
- 服务端版新增 `RemoteRepository`
- 手机端可复用 `Models.swift` 中的数据结构和评分逻辑
