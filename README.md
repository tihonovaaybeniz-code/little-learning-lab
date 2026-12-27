# 小芽游戏盒

八款可以离线玩的中文亲子游戏。孩子可以给小动物做一顶帽子，开一间小店，沿着脚印找出寄信的人，或者和大人一起，给同一个故事选一个新结局。

[下载全部作品](https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/tag/v1.0.0) · [每款怎么玩](docs/玩法.md) · [从源码构建](docs/构建.md) · [验证范围](docs/验证.md) · [隐私说明](docs/隐私.md)

## 挑一款开始

<table>
<tr>
<td align="center" width="25%"><a href="https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/paint-1.0.0.apk"><img src="islands/paint/icon.png" width="88" alt="画室"><br><b>小芽彩虹画室</b></a><br>20 座岛 · 120 关<br>调色、画线、做玩具</td>
<td align="center" width="25%"><a href="https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/math-1.0.0.apk"><img src="islands/math/icon.png" width="88" alt="数学"><br><b>小芽数学乐园</b></a><br>24 座岛 · 144 关<br>分点心、摆图案、量长短</td>
<td align="center" width="25%"><a href="https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/english-1.0.0.apk"><img src="islands/english/icon.png" width="88" alt="英语"><br><b>小芽英语小镇</b></a><br>18 座岛 · 108 关<br>听单词、逛商店、演对话</td>
<td align="center" width="25%"><a href="https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/post-1.0.0.apk"><img src="post/art/icon.png" width="88" alt="识字"><br><b>小芽识字邮局</b></a><br>30 座岛 · 1,200 字<br>看故事、描笔画、读单字</td>
</tr>
<tr>
<td align="center"><a href="https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/cloud-1.0.0.apk"><img src="cloud/assets/icons/post.png" width="88" alt="花信"><br><b>云朵花信</b></a><br>26 个故事任务<br>找线索、送花信、换装</td>
<td align="center"><a href="https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/theatre-1.0.0.apk"><img src="docs/firefly.svg" width="88" alt="剧场"><br><b>萤火剧场</b></a><br>52 个双路线故事<br>做选择、帮朋友、听回信</td>
<td align="center"><a href="https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/fleet-1.0.0.apk"><img src="docs/fleet.svg" width="88" alt="车队"><br><b>风车岛小车队</b></a><br>96 种交通工具<br>听音、猜影子、开车入库</td>
<td align="center"><a href="https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/bridge.html"><img src="docs/bridge.svg" width="88" alt="心愿桥"><br><b>心愿桥</b></a><br>浏览器单关短篇<br>搭三块桥板，认一个“三”</td>
</tr>
</table>

**第一次玩**可以先下载 [心愿桥](https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/bridge.html)，用支持 WebGL 2 的现代浏览器打开这个文件。场景、对白和播放逻辑都在文件中。先点一下画面开启声音，静音时也能跟着字幕玩。

**在安卓手机或平板上玩**，点上方某个游戏的名字下载对应 APK，横屏使用。每款独立安装，进度留在本机。画室、数学、英语、识字、花信支持 Android 7.0 起的 32 位和 64 位 ARM 设备。小车队使用原生 Java。剧场需要 Android 8.0 或以上的 64 位 ARM 设备。所有安卓包都以 Android 16 为目标版本。

[文件校验值](https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/SHA256SUMS.txt) · [小车队的 96 个三维模型](https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/download/v1.0.0/fleet-models.zip)

## 和孩子一起玩

- 一次挑一件小事。今天把桥搭好就可以收工，明天再看桥的另一头有什么。
- 数学可以先摆，再说理由。画画允许重画和自由创作，英语可以先听后说。识字里的字表是可探索的内容量，家长可以按孩子兴趣选用。
- 英语的回声功能供孩子自己听。识字的跟读功能在本机判断音节，可能听错，也不评声调。两者都只在家长同意、系统授权和玩家主动操作后短时收音。
- 没有账号、广告和应用内购买。安卓发行包不申请联网权限。作品导出到系统相册前有单独的确认步骤。

## 从哪里读代码

| 工程 | 游戏 | 入口 |
| --- | --- | --- |
| [成长乐园](islands/) | 画室、数学、英语 | [按科目装配场景](islands/common/main.gd) · [本地进度](islands/common/journal.gd) |
| [识字邮局](post/) | 识字 | [导航与输入](post/src/town.gd) · [字卡](post/src/journey.json) · [安卓跟读](tools/android/voice/) |
| [云朵花信](cloud/) | 花信 | [主场景](cloud/scenes/main.tscn) · [故事表](cloud/levels/journey.json) |
| [萤火剧场](theatre/) | 剧场 | [核心逻辑](theatre/Assets/Firefly/) · [故事原稿](tools/chapters.txt) |
| [风车岛小车队](fleet/) | 车队 | [安卓源码](fleet/app/src/main/java/cn/windfleet/island/) · [模型导出](fleet/tools/models.py) |
| [心愿桥](bridge/) | 离线网页 | [交互状态](bridge/trip.mjs) · [场景](bridge/game.js) |

代码库带有游戏实际使用的场景、模型、课程、对白和音效。日常改代码不需要重新生成素材，也不需要申请语音服务密钥。编译安卓识字包前，按[构建说明](docs/构建.md)下载并校验离线识别依赖。

## 授权和参与

项目中有权授权的原创代码、课程文本、工具与自制模型按 [MIT 许可证](LICENSE) 开放。字体、字形数据、表情插图、引擎及其依赖各有许可，使用或分发前请读[第三方与素材说明](THIRD_PARTY_NOTICES.md)。部分插图和语音使用生成工具制作，仓库不附带模型权重或任何家庭录音。

[参与开发](CONTRIBUTING.md) · [反馈安全问题](SECURITY.md)
