# 安全反馈

请优先通过仓库的[私密漏洞报告入口](https://github.com/tihonovaaybeniz-code/little-learning-lab/security/advisories/new)提交安全问题。若页面暂不可用，可先在公开问题区只说明需要一条私密联络途径，不要公开复现细节或敏感文件。

请注明游戏名称、版本号、安卓大版本或浏览器版本、复现步骤与可能的影响。用测试存档和合成数据复现。请删除令牌、姓名、设备序列号、相册路径、录音与照片。请勿上传儿童个人信息、整机日志、签名文件或账户资料。

## 核对公开安装包

从[正式发行页](https://github.com/tihonovaaybeniz-code/little-learning-lab/releases/tag/v1.0.0)获取文件和 `SHA256SUMS.txt`。下面的示例用 macOS 自带的 `shasum` 校验同目录中下载的画室文件，再用 Android SDK 的 `apksigner` 查验证书。

```bash
grep '  paint-1.0.0.apk$' SHA256SUMS.txt | shasum -a 256 -c -
apksigner verify --verbose --print-certs paint-1.0.0.apk
```

七款安卓应用在 1.0.0 采用同一张发布证书。证书 SHA-256 为 `535a0efb79a855cd95bc25d12f049b4c22a1146f0558c6816ff00ed05b00fb74`。请将文件摘要与证书摘要分别核对。若结果异常，保留原有应用并停止安装。

[数据与家长控制](docs/隐私.md) · [构建方法](docs/构建.md)
