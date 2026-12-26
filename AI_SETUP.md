# 阿朵 AI 服务与语音输入

通用文本输出接口是 `AIManager.generate_text(prompt, system_prompt, max_tokens)`，返回格式如下：

```gdscript
{"success": true, "text": "模型输出", "error": ""}
```

请求失败时 `success` 为 `false`，具体原因在 `error` 中。接口使用兼容 OpenAI Chat Completions 的服务。

## 配置来源与优先级

从高到低：

1. `user://ado_ai.cfg`（首页「AI 连接」保存的 URL / Key / 模型）
2. 环境变量 `ADO_AI_API_URL` / `ADO_AI_API_KEY` / `ADO_AI_MODEL`
3. 本机 `ado_ai.local.json`（项目根目录；导出后为 exe 同目录）

也就是说，首页保存过的配置会覆盖环境变量和本机文件；环境变量只填补本机文件里空着的字段。

首页启动时会自动测试一次连接。测试失败也可以点「先离线体验」进入游戏：两个故事、结算、反思和终章都能离线走完，只是第一层直接显示预设反馈、结算跳过 AI 过场与训练聊天。

`ado_ai.local.json` 不会打进导出包，也已加入 `.gitignore`；不要把密钥随游戏分享。

## 环境变量示例

```powershell
$env:ADO_AI_API_URL = "https://你的服务地址/v1/chat/completions"
$env:ADO_AI_API_KEY = "你的密钥"
$env:ADO_AI_MODEL = "服务支持的模型名"
& "D:\Godot_v4.6.2-stable_win64.exe" --path "D:\杂货店"
```

## 三层 AI 与第一层：选项后的即时反馈

当前工程按设计稿接了三层：

| 层 | 位置 | 做法 |
| --- | --- | --- |
| 第一层 | 故事分支节点 | 预设话术 + AI 润色，贴合当前场景 |
| 第二层 | 结算的反思之后 | `send_guided_reflection()` 自由生成回应（原逻辑） |
| 第三层 | 结算流程后段 | `TrainingBank` + `ReflectionChatUI` 训练聊天（原逻辑） |

### 第一层的数据格式

每个选项的 `next` 分支节点都要有一个 `{{aduo}}` 占位符和一句 `feedback_base`：

```json
"n1_a": {
  "speaker": "阿朵",
  "mood": "neutral",
  "text": "纪云月的脸有点红，肩膀也缩着，还在不停翻书包。\n\n{{aduo}}\n\n内心独白：借一支笔不就行了吗？她怎么这么着急？",
  "feedback_base": "你有没有注意到，她翻书包的时候脸有点红、肩膀缩着——她看起来挺着急的哦。",
  "next": "n2"
}
```

`DialogueManager` 在显示分支前调用 `AIManager.polish_choice_feedback()`，把 `{{aduo}}` 替换成 `阿朵：<润色后的台词>`。AI 未配置、请求失败或处于离线模式时，直接显示 `feedback_base`，不阻塞故事。

### 润色约束与性能

- 提示词要求保留预设的开头、关键词、判断方向、具体线索与句式，只补入当前场景已有的动作/表情/声音；不整段重写，不新增事实，不提分数/评分/第几阶，不评价玩家对错；预设不提问就不加问题；不超过 70 字。
- 单次超时 12 秒；按“故事 + 节点 + 选项 + 预设”做会话内缓存，重看故事不重复请求；修改 AI 配置会清空缓存。
- 离线模式（首页「先离线体验」）下 `AIManager.is_configured()` 返回 false，第一层直接走预设，第二层跳过 AI 过场，第三层不打开训练聊天，避免逐选项等待网络超时。
- 数据检查会要求每个选项的 `next` 分支都有 `feedback_base` 与 `{{aduo}}`，每个“阿朵 + next”分支都必须有预设。

### 2026-12-11 实测

- 许乐乐 n1_a（0 分）：预设“你有没有注意到，她翻书包的时候脸有点红、肩膀缩着——她看起来挺着急的哦。”→“你有没有注意到，她翻书包的时候脸有点红、肩膀也缩着——她看起来挺着急的哦。”
- 许乐乐 n1_b（1 分）：预设“你看到她着急了，但觉得借到笔就没事了，对不对？不过她一直看钟——比起没有笔，她可能更担心考试要开始了。”→“你看到她着急了，觉得借到笔就没事了，对吧。可她翻书时总往钟那边看——比起没笔，她可能更担心考试快开始了。”
- 方瑶 m2_a（0 分，预设不提问）：预设“现在觉得没用也没关系。你可以给自己一点时间，再决定要不要试试。”→“现在觉得没用也没关系，先把书包收好。你可以给自己一点时间，再决定要不要试试。”（没有硬加问题）

## 语音输入（语音转文字）

结算的反思表单里有「语音输入」按钮：按一次开始录音，再按一次结束，录音会发送到 OpenAI 兼容的 `POST /audio/transcriptions` 接口，识别出的文字会追加到输入框。原来的「录下原因」仍然只把 WAV 保存在本机，两者互不影响。

### 配置

优先级与对话 AI 相同：

1. `user://ado_ai.cfg` 的 `[asr]` 段（首页「语音输入设置」保存）
2. 环境变量 `ADO_ASR_API_URL` / `ADO_ASR_API_KEY` / `ADO_ASR_MODEL` / `ADO_ASR_LANGUAGE`
3. `ado_ai.local.json` 的 `asr_url` / `asr_key` / `asr_model` / `asr_language`

默认值：

- URL：`https://api.openai.com/v1/audio/transcriptions`
- 模型：`whisper-1`
- 语言：`zh`

填完整 URL 最稳；只填域名会补 `/v1/audio/transcriptions`，以 `/v1` 结尾会补 `/audio/transcriptions`。

### 示例

OpenAI Whisper：

```json
{
  "api_url": "https://api.deepseek.com/chat/completions",
  "api_key": "sk-...",
  "api_model": "deepseek-chat",
  "asr_url": "https://api.openai.com/v1/audio/transcriptions",
  "asr_key": "sk-...",
  "asr_model": "whisper-1",
  "asr_language": "zh"
}
```

本地服务（faster-whisper-server / whisper.cpp server 等），localhost / 127.0.0.1 / 192.168.* / 10.* / 172.16–31.* 允许不填 Key：

```json
{
  "asr_url": "http://127.0.0.1:9000/v1/audio/transcriptions",
  "asr_model": "whisper-1",
  "asr_language": "zh"
}
```

也可以只设环境变量：

```powershell
$env:ADO_ASR_API_URL = "http://127.0.0.1:9000/v1/audio/transcriptions"
$env:ADO_ASR_MODEL = "whisper-1"
$env:ADO_ASR_LANGUAGE = "zh"
```

### 隐私与失败处理

- 只有按下「语音输入」并结束时才会上传录音；「录下原因」的录音只存在本机。
- 识别用的临时 WAV 在拿到结果或失败后删除；「录下原因」的 WAV 保留在 `user://recordings/`。
- 未配置时按钮会提示去首页「语音输入设置」填写地址和 Key；没有麦克风、网络失败、Key 无效、录音过长都会在表单底部给出中文提示，不会中断结算。
- 自动测试套件覆盖了 URL 补全、multipart 构造、返回解析、配置合并和未配置降级；2026-11-16 用本地 mock 转写服务跑通了真实 HTTP 上传与中文返回。**真实 OpenAI/第三方语音服务尚未用密钥实测**，配置后需要手动说一句话验收。

## 当前验证结果

2026-11-12 使用本机 `user://ado_ai.cfg` 中的 DeepSeek 配置实测：

- `AIManager.test_api()` 返回成功，提示「API 连接成功」。
- 一次短文本生成返回「连接成功」。

配置里的模型名是 `deepseek-flash`。DeepSeek 官方没有这个 ID，`AIManager._normalize_model_for_provider()` 会在请求前把 `flash` / `deepseek-flash` 映射为 `deepseek-chat`；如果换成别家兼容服务，请在首页「AI 连接」把模型改成对方实际支持的 ID。

## 模型名与地址的处理

- 只填域名（如 `https://api.deepseek.com`）会自动补 `/chat/completions`。
- 以 `/v1` 结尾会补 `/chat/completions`；其他地址默认补 `/v1/chat/completions`。
- 请求遇到 404 时会自动尝试在 `/v1/chat/completions` 与 `/chat/completions` 之间切换，成功后写回配置。
- Key 以 `Bearer ` 开头会自动去掉。

## 训练题库

题库在 `training/data/training_scenarios.json`。每题包含唯一 `id`、`dimension`、`title`、`situation`、`goal` 和 `question`。当前按故事选项的最低平均分维度优先推送，练习中不会重复同一道题。离线模式下不会打开训练聊天。
