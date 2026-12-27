# 授权、鸣谢与素材来源

[主许可证](LICENSE)采用 MIT。它适用于本项目贡献者有权授权的原创代码、关卡、文字、自制模型和工具。对生成或加工素材中由贡献者享有的权利，也按主许可证授权。下列第三方文件和运行组件保留各自许可。分发相应文件时请一起保留作者信息与许可原文。

## 字体、笔画和插图

| 资源 | 用途与来源 | 随附许可 |
| --- | --- | --- |
| [霞鹜 975 圆体](https://github.com/lxgw/975Yuan) | 画室、数学、英语、剧场的界面与部分标题字。识字邮局的游戏内子集另取名 Wish Round | SIL OFL 1.1，见[成长乐园](islands/common/fonts/OFL-975.txt)、[邮局](post/fonts/OFL-975.txt)、[剧场](theatre/Assets/Resources/OFL-975.txt) |
| [霞鹜文楷](https://github.com/lxgw/LxgwWenKai) | 花信的故事文字子集 CloudPostStory | [SIL OFL 1.1](cloud/assets/fonts/lxgw-OFL.txt) |
| [思源黑体系列的 Noto Sans SC](https://github.com/notofonts/noto-cjk) | 花信的 CloudPostRounded 子集与车队界面 | SIL OFL 1.1，见[花信](cloud/assets/fonts/noto-OFL.txt)与[小车队](fleet/app/src/main/assets/fonts/OFL.txt) |
| [Hanzi Writer Data 2.0.1](https://github.com/chanind/hanzi-writer-data) | 源自 [Make Me A Hanzi](https://github.com/skishore/makemeahanzi)。2026 年 12 月 19 日选取 1,200 个字的中心线，保留笔序，翻转纵轴、等比居中和取整。原字体版权归文鼎科技所有 | 数据文件 [medians.json](post/src/medians.json) 依 [Arphic Public License](post/licenses/ARPHICPL.txt) 单独公开，内有修改声明，另见[来源说明](post/licenses/笔画与插图.txt) |
| [Fluent UI Emoji](https://github.com/microsoft/fluentui-emoji/tree/1ffb34c752ecf5d402f04cfb4b392c77f57c54bc/assets) | 学习游戏中的部分物件和图标，来自 Microsoft 的三维表情图 | MIT，见[成长乐园](islands/common/licenses/Fluent-Emoji.txt)与[邮局](post/licenses/Fluent-Emoji.txt) |

## 引擎与构建工具

- 五个安卓应用使用 [Godot](https://godotengine.org/license/)。相关工程随附引擎许可和组件清单，见[成长乐园](islands/common/licenses/)、[邮局](post/licenses/)与[花信](cloud/assets/licenses/)。
- 心愿桥使用 [Three.js](https://github.com/mrdoob/three.js) 0.180.0，遵循 [MIT 许可](bridge/Three.LICENSE)。单文件构建保留该声明。构建工具 [esbuild](https://github.com/evanw/esbuild) 采用 MIT。
- 小车队含 [Gradle Wrapper](https://github.com/gradle/gradle) 8.14.3 启动文件。JAR 的 `META-INF/LICENSE` 保留许可原件，另附 [Apache License 2.0](licenses/Apache-2.0.txt)。单元测试使用 [JUnit 4.13.2](https://github.com/junit-team/junit4)，不打入应用。
- 萤火剧场需单独取得 [Unity](https://unity.com/legal/terms-of-service/software) 编辑器及安卓构建支持。游戏源码的授权不覆盖 Unity 编辑器、运行时及其第三方模块。重建和分发应用时请遵循所用版本的条款。
- Android SDK、JDK、Blender、FFmpeg 和各 Python 包由开发者按需单独安装。仓库不附带这些开发环境。

## 本机语音识别

识字邮局的安卓包使用 [sherpa-onnx 2.0.4](https://github.com/k2-fsa/sherpa-onnx/releases/tag/v2.0.4)、ONNX Runtime 和 [Zipformer 中文移动模型](https://github.com/k2-fsa/sherpa-onnx/releases/tag/kws-models)。构建时从上游取得并校验，应用随包离线加载。

- [sherpa-onnx 的 Apache 2.0 许可](post/licenses/Sherpa-ONNX-LICENSE.txt)
- [ONNX Runtime 的 MIT 许可](post/licenses/ONNXRuntime-LICENSE.txt)与[第三方清单](post/licenses/ONNXRuntime-ThirdPartyNotices.txt)
- [模型原始说明](licenses/zipformer-model.md)标明 Apache License 2.0。包内文件采用较短的名称，模型参数未修改。见[运行组件记录](post/licenses/voice-components.txt)与[来源及摘要](tools/fetch_voice.py)。

## 自制和生成素材

- 角色、向导、车辆、舞台道具和网页角色由本项目代码或[建模脚本](tools/cloud/models.py)组装。部分场景、绘本插图和底图使用生成式工具辅助制作。保留文件内原有的来源标记。
- 公开版使用 [Kokoro 1.0](https://huggingface.co/hexgrad/Kokoro-82M) 和 [Kokoro 1.1 中文版](https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh) 的预设声音，在本机从文案合成。模型通过 [sherpa-onnx 提供的转换版](https://k2-fsa.github.io/sherpa/onnx/tts/pretrained_models/kokoro.html) 使用，模型权重、音色表和词典不随仓库或发行包分发。
- 项目用代码生成物件反馈、环境声和车辆拟音。素材入口与重建方法见[素材制作](docs/素材制作.md)。
- 项目不授予第三方商标、人物身份或品牌背书权利。新增素材请同时记录其来源、修改和再分发条件。

[返回游戏盒](README.md)
