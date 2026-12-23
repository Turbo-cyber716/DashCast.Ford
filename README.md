# DashCast.Ford · CarPlay 无线亿连投屏

面向福特无线 Wi-Fi 亿连（EasyConn / CarbitLink）车机的 iPhone CarPlay 投屏项目，重点适配 **2022 改款 – 2025 款福特蒙迪欧 27 英寸横屏（4032×756）**。应用在 iPhone 本机建立 CarPlay 会话并实时显示本机画面，经 VideoToolbox 转码后通过亿连 Wi-Fi 通道输出至车机屏幕，同时支持车机触控回传。

本项目基于 [shaoqilan/DashCast.Haojue](https://github.com/shaoqilan/DashCast.Haojue) 二次开发，原始上游为 [thomasdye12/tds-car-kit](https://github.com/thomasdye12/tds-car-kit)，继续采用 **GPL-3.0-or-later** 许可。详细来源与第三方许可见 [NOTICE](NOTICE)、[LICENSE](LICENSE) 与 [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt)。

> 社区实验项目，非 Apple、福特（Ford）、豪爵或亿连（Carbit）官方产品。实际效果以具体车机、手机和 iOS 版本测试为准。

## 主要适配内容

专注于 **2022 改款 – 2025 款福特蒙迪欧 27 英寸横屏（4032×756 / 推荐半屏 2016×756）**，不再保留豪爵仪表或其他品牌车机的适配入口：

- **动态分辨率与亿连协商**：支持最大 `4096×4096` 的视频尺寸协商，按车机 `0x0010` 请求的宽高、帧率与码率动态适配输出；占位画面尺寸不一致时自动按协商分辨率重编码。
- **蒙迪欧半屏预设与自动匹配**：设置页支持选择 CarPlay 分辨率，默认 **自动匹配车机（默认 2016×756 蒙迪欧半屏）**，另内置 `2016×756`、`1920×720`、`1600×720`、`1280×720`、`1024×600`、`800×480` 预设；首次连接车机后自动记录协商尺寸，后续直接点对点渲染。
- **高分辨率 H.264 转码**：VideoToolbox 编码升级为 `H.264 Baseline AutoLevel`，按像素规模动态调整目标码率（`2016×756` 为 8 Mbps，更大宽屏最高 10 Mbps）。
- **宽屏显示比例适配**：大屏 CarPlay 按约 155 PPI 动态计算物理宽高，在 27 英寸半屏下呈现更舒适的 2x 布局比例。
- **车机触控回传**：解析亿连 `0x40010` 单指触控事件，按等比缩放区域反向映射至 CarPlay HID 坐标，并在设置中提供开关（默认开启）。
- **有界连接重试**：车机连接采用 90 秒总期限、最多 3 轮尝试；Wi-Fi / IPv4 等待、自动发现与 EasyConn 握手失败均进入受控重试，后台执行时间到期会主动结束本轮，不无限重连。
- **统一后台会话管理**：CarPlay 与车机连接共用现有实时活动和静音音频保活配置；仅在会话活动时启停，不因停止 CarPlay 而误关仍在使用的车机连接保活。后台持续运行仍受 iOS 调度限制。
- **本机画面预览与连接引导**：首页直接展示本机 CarPlay 画面预览、实时握手状态与错误提示、4 步可视化连接引导，以及点击预览区/按钮进入横屏全屏操控。
- **兼容 xcertplay Remote MFI 远程认证**：支持在「设置 → CarPlay 认证（MFi）」中切换**远程 MFi 服务**（兼容 `shilapi/xcertplay` 的 `GET /mfi/certificate`、`POST /mfi/sign`、`POST /mfi/reset`、可选 Bearer Token、MFI v2/v3 与 BAA 证书，内置连通性测试）或**本地文件**模式。

## 其他功能

- 独立控制“连接车机”与“开启 CarPlay”，支持占位画面与横屏全屏操作。
- 支持扫码与手动配置 Wi-Fi；IP 留空时自动通过 `_EasyConn._tcp` mDNS 与系统 Wi-Fi 网关发现车机。
- 声音保留在 iPhone 当前输出设备（建议手机通过蓝牙连接车机播放音频）。
- 支持左右舵、方角画面、可配置 CarPlay 控制端口、仪表天气（Open-Meteo）、快捷指令自动化、可选后台保活实验，以及文件 App `Logs` 日志记录。

## 连接步骤

1. **安装应用**：从 GitHub Actions 下载未签名 IPA 并自签安装（建议保留 `TDSCarKitActivity.appex` 扩展）。
2. **配置 MFi 认证（开启本机 CarPlay 需要，两种方式任选其一）**：
   - **远程 MFi 服务（xcertplay API）**：在「设置 → CarPlay 认证（MFi）」选择「远程 MFi 服务」，填写服务地址和可选 Bearer Token，点击「测试远程认证连接」确认通过。
   - **本地文件**：将自备的 `certificate.p7b`、`leaf.cer`、`private.x963` 放入 iPhone「文件 App → 我的 iPhone → ford carplay → `Identity`」目录后返回应用。
3. **连接车机网络与蓝牙**：在蒙迪欧车机以分屏/半屏模式打开无线亿连；iPhone 连接车机 Wi-Fi 并授予本地网络权限，蓝牙连接车机以输出音频。
4. **连接车机并开启 CarPlay**：在 App 扫码或设置中保存 Wi-Fi 名称与密码（IP 可留空自动发现），点击「连接车机」后车机将显示占位画面；点击「开启CarPlay」即可在本机预览并同步投屏到车机（暂未放入认证文件时，也可先完成车机连接以验证亿连通道与分辨率）。

更多构建与安装细节见 [构建与安装](docs/BUILDING.md)。

## GitHub Actions 构建

推送至 `main` 或手动触发 **Unsigned iOS IPA** 即可运行测试并构建 arm64 Release 未签名 IPA：

[打开 Actions](https://github.com/ccb6d/DashCast.Ford/actions/workflows/unsigned-ios.yml)

## 目录结构

| 目录 | 说明 |
| --- | --- |
| `App` | iOS 界面、本机 CarPlay、亿连动态协商与触控回传 |
| `Sources` | 协议、加密、视频配置与媒体核心模块 |
| `Activity`、`Shared` | 实时活动扩展及共享模型 |
| `Tests`、`Tools` | 协议单测、视频/触控冒烟测试与构建脚本 |
| `ThirdParty` | 第三方许可声明 |

## 许可证与上游归属

- 上游项目：[shaoqilan/DashCast.Haojue](https://github.com/shaoqilan/DashCast.Haojue)、[thomasdye12/tds-car-kit](https://github.com/thomasdye12/tds-car-kit)（**GPL-3.0-or-later**）
- AirPlay / MFi 协议实现参考或改编自 PlayPort、DiPlay / xcertplay
- 内置 BigInt 采用 MIT 许可；天气数据来源 Open-Meteo（CC BY 4.0）
- 完整版权与许可文本见 [LICENSE](LICENSE)、[NOTICE](NOTICE) 与 [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt)
