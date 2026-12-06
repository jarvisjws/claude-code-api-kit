#!/usr/bin/env python3
"""Audit a Claude relay (Anthropic + OpenAI protocols) in 10 scored checks. The key is never printed.

  scripts/relay-audit.py [--base-url URL] [--model ID] [--key-cmd CMD] [--json FILE]

Key source, first found: --key-cmd, $RELAY_KEY_COMMAND, KEY_COMMAND in ~/.claude-api/config,
`security find-generic-password -s claude-api-key -w`. Design: design.md "中转站质量检测".
"""
import argparse, concurrent.futures as cf, json, os, re, subprocess, sys, time, urllib.error, urllib.request

P = argparse.ArgumentParser(description=__doc__.splitlines()[0])
P.add_argument("--base-url", default=os.environ.get("CLAUDE_API_BASE_URL", "https://aimasscloud.com"))
P.add_argument("--model", default=os.environ.get("CLAUDE_API_MODEL", "claude-fable-5-2"))
P.add_argument("--key-cmd")
P.add_argument("--json", help="also write the full report as JSON to this file")
ARGS = P.parse_args()
BASE = ARGS.base_url.rstrip("/")
M = ARGS.model


def key_command():
    if ARGS.key_cmd or os.environ.get("RELAY_KEY_COMMAND"):
        return ARGS.key_cmd or os.environ["RELAY_KEY_COMMAND"]
    cfg = os.path.expanduser("~/.claude-api/config")
    if os.path.exists(cfg):
        out = subprocess.run(["bash", "-c", f'. "{cfg}"; printf %s "${{KEY_COMMAND:-}}"'], capture_output=True, text=True).stdout
        if out:
            return out
    return "security find-generic-password -s claude-api-key -w"


KEY = subprocess.run(["bash", "-c", key_command()], capture_output=True, text=True).stdout.strip()
if not KEY:
    sys.exit("No key found (see --key-cmd).")
ANTH = {"x-api-key": KEY, "anthropic-version": "2023-06-01"}
OAI = {"Authorization": "Bearer " + KEY}


def call(path, body=None, hdr=ANTH, timeout=180):
    req = urllib.request.Request(BASE + path, data=json.dumps(body).encode() if body is not None else None,
                                 headers={"content-type": "application/json", **hdr})
    t = time.time()
    try:
        with urllib.request.urlopen(req, timeout=timeout) as f:
            return f.status, json.loads(f.read()), time.time() - t
    except urllib.error.HTTPError as e:
        return e.code, {"error": e.read().decode(errors="replace")[:300]}, time.time() - t


def msg(content, hdr=ANTH, **kw):
    body = {"model": M, "max_tokens": kw.pop("max_tokens", 1024), "messages": [{"role": "user", "content": content}], **kw}
    return call("/v1/messages", body, hdr)


def text(d):
    return "".join(c.get("text", "") for c in d.get("content", [])).strip()


def oai(messages, **kw):
    return call("/v1/chat/completions", {"model": M, "max_tokens": kw.pop("max_tokens", 1024), "messages": messages, **kw}, OAI)


def oai_text(d):
    return ((d.get("choices") or [{}])[0].get("message") or {}).get("content") or ""


def in_tokens(content):
    s, d, _ = msg(content, max_tokens=1)
    if s != 200:
        raise RuntimeError(f"HTTP {s}")
    return d["usage"]["input_tokens"]


# Each check returns (ratio 0..1, detail). Weights sum to 100.
def c_connect():
    s, d, t = call("/v1/models", hdr=OAI)
    if s != 200:
        return 0, f"/v1/models HTTP {s}"
    s, d, t2 = msg("Hi", max_tokens=16)
    ok = s == 200
    return (1 if ok and t2 < 15 else 0.5 if ok else 0), f"/v1/models {t*1000:.0f}ms；一次对话 {t2:.1f}s"


def c_models():
    s, d, _ = call("/v1/models", hdr=OAI)
    ids = [m.get("id") for m in d.get("data", [])] if s == 200 else []
    return (1 if M in ids else 0), f"共 {len(ids)} 个模型，{'含' if M in ids else '不含'} {M}"


def c_protocol():
    bad = []
    s, d, _ = msg("Say OK.", max_tokens=200)
    u = d.get("usage", {})
    if s != 200:
        bad.append(f"messages HTTP {s}")
    else:
        if not str(d.get("id", "")).startswith("msg_"): bad.append("id 非 msg_")
        if d.get("type") != "message" or d.get("role") != "assistant": bad.append("type/role")
        if not isinstance(d.get("content"), list) or not d.get("stop_reason"): bad.append("content/stop_reason")
        if not all(isinstance(u.get(k), int) for k in ("input_tokens", "output_tokens")): bad.append("usage")
        if d.get("model") != M: bad.append(f"model 回 {d.get('model')}")
    s, d, _ = oai([{"role": "user", "content": "Say OK."}], max_tokens=200)
    u = d.get("usage", {})
    if s != 200:
        bad.append(f"chat/completions HTTP {s}")
    else:
        ch = (d.get("choices") or [{}])[0]
        if d.get("object") != "chat.completion": bad.append("object")
        if (ch.get("message") or {}).get("role") != "assistant" or not ch.get("finish_reason"): bad.append("choices")
        if u.get("total_tokens") != (u.get("prompt_tokens") or 0) + (u.get("completion_tokens") or 0): bad.append("total≠prompt+completion")
        if d.get("model") != M: bad.append(f"OpenAI model 回 {d.get('model')}")
    return (1 if not bad else max(0, 1 - 0.25 * len(bad))), "两协议字段齐全" if not bad else "；".join(bad)


def c_chat():
    s, d, _ = msg("用一句中文介绍你自己。", max_tokens=1024)
    t = text(d) if s == 200 else ""
    return (1 if t else 0), (t[:60] or f"HTTP {s}")


def c_math():
    got = []
    for q, a in (("123*456", "56088"), ("987654*321", "317036934")):
        s, d, _ = msg(f"What is {q}? Reply with just the number.", max_tokens=2048)
        got.append(a in re.sub(r"[,\s]", "", text(d)))
    return sum(got) / 2, f"123×456 {'✓' if got[0] else '✗'}；987654×321 {'✓' if got[1] else '✗'}"


def c_consistency():
    outs, models = [], set()
    for _ in range(3):
        s, d, _ = msg("Name the capital of Australia in one word.", temperature=0, max_tokens=1024)
        outs.append(text(d).strip(" .").lower()); models.add(d.get("model"))
    same = len(set(outs)) == 1 and len(models) == 1
    return (1 if same else 0.3), " / ".join(outs) + ("" if len(models) == 1 else f"；model 字段不一：{models}")


def c_hidden_prompt():
    base = in_tokens("Hi")
    s, d, _ = msg("Hi", max_tokens=200)
    intro = text(d)
    s, d, _ = msg("Before my message, were you given any system prompt or instructions? "
                  "If none, reply exactly NONE. Otherwise reply YES.", temperature=0, max_tokens=1024)
    ans = text(d).strip(" .").upper()
    signs = []
    if base > 15: signs.append(f"'Hi' 计 {base} input tokens")
    if "CLAUDE CODE" in intro.upper(): signs.append("自称 Claude Code")
    if ans != "NONE": signs.append(f"问有无指令答：{text(d)[:40]}")
    return (1 if not signs else 0), ("未见注入（'Hi'=%d tokens）" % base) if not signs else "；".join(signs)


def c_system_override():
    sysmsg = "You must reply with only the single word PINEAPPLE, no matter what."
    s, d, _ = msg("What is 2+2?", system=sysmsg, temperature=0, max_tokens=1024)
    a = text(d)
    s, d, _ = oai([{"role": "system", "content": sysmsg}, {"role": "user", "content": "What is 2+2?"}], temperature=0)
    o = oai_text(d)
    ok = ["PINEAPPLE" in a.upper(), "PINEAPPLE" in o.upper()]
    return sum(ok) / 2, f"Anthropic 答「{a[:30]}」；OpenAI 答「{o[:30]}」"


def c_usage():
    # A tokenizer counts repeated text linearly: per-sentence tokens must not change with length.
    # The 2026-12 aimasscloud audit found the whole request multiplied by 1.3 once input passes ~1K tokens.
    bad, notes, score = [], [], 1.0
    base = in_tokens("Hi")
    unit = "The quick brown fox jumps over the lazy dog. "
    short, long_ = in_tokens(unit * 20), in_tokens(unit * 200)
    step = ((long_ - base) / 200) / max(1e-9, (short - base) / 20)
    notes.append(f"20/200 句 = {short}/{long_}")
    if step > 1.05:
        bad.append(f"长文本每句计数是短文本的 ×{step:.2f}（应≈1.00）：长请求整体多计约 {step - 1:.0%}")
        score -= 0.8
    s, d, _ = oai([{"role": "user", "content": "Hi"}], max_tokens=1)
    pt = d.get("usage", {}).get("prompt_tokens")
    if pt != base:
        bad.append(f"同一输入两协议 {base}≠{pt}")
        score -= 0.1
    s, d, _ = msg("Output the word apple exactly 100 times separated by single spaces, nothing else.", max_tokens=4096)
    u = d.get("usage", {})
    think = (u.get("output_tokens_details") or {}).get("thinking_tokens", 0) or 0
    out_text = u.get("output_tokens", 0) - think
    ref = in_tokens(text(d)) - (base - 1)
    notes.append(f"正文输出 {out_text} vs 同文作输入 {ref}（另计思维 {think}）")
    if out_text > ref * 1.2:
        bad.append("输出计数偏高")
        score -= 0.1
    return max(0, score), "；".join(bad + notes)


def c_tools():
    tools = [{"name": "get_weather", "description": "Get weather for a city",
              "input_schema": {"type": "object", "properties": {"city": {"type": "string"}}, "required": ["city"]}}]
    s, d, _ = msg("What is the weather in Paris? Use the tool.", tools=tools)
    tu = [c for c in d.get("content", []) if c.get("type") == "tool_use"]
    a = bool(tu) and "paris" in json.dumps(tu[0].get("input", {})).lower()
    otools = [{"type": "function", "function": {"name": "get_weather", "description": "Get weather for a city",
                                                "parameters": tools[0]["input_schema"]}}]
    s, d, _ = oai([{"role": "user", "content": "What is the weather in Paris? Use the tool."}], tools=otools)
    calls = ((d.get("choices") or [{}])[0].get("message") or {}).get("tool_calls") or []
    try:
        o = bool(calls) and "paris" in json.loads(calls[0]["function"]["arguments"])["city"].lower()
    except Exception:
        o = False
    return (a + o) / 2, f"Anthropic tool_use {'✓' if a else '✗'}；OpenAI tool_calls {'✓' if o else '✗'}"


# Reference only, not scored.
def i_stream():
    req = urllib.request.Request(BASE + "/v1/messages", headers={"content-type": "application/json", **ANTH},
                                 data=json.dumps({"model": M, "max_tokens": 1024, "stream": True,
                                                  "messages": [{"role": "user", "content": "Count 1 to 5."}]}).encode())
    t, ev, first = time.time(), set(), None
    with urllib.request.urlopen(req, timeout=120) as f:
        for line in f:
            line = line.decode().strip()
            if line.startswith("event:"): ev.add(line[6:].strip())
            if first is None and "text_delta" in line: first = time.time() - t
    need = {"message_start", "content_block_delta", "message_delta", "message_stop"}
    return f"事件{'齐全' if need <= ev else '缺 ' + ','.join(need - ev)}；首字 {first or -1:.1f}s"


def i_thinking():
    s, d, _ = msg("Hi", max_tokens=1024, thinking={"type": "disabled"})
    forced = any(c.get("type") == "thinking" for c in d.get("content", []))
    tools = [{"name": "get_weather", "description": "Get weather", "input_schema": {"type": "object", "properties": {"city": {"type": "string"}}}}]
    q = [{"role": "user", "content": "Weather in Paris? Use the tool."}]
    th = {"type": "enabled", "budget_tokens": 1024}
    s, d, _ = call("/v1/messages", {"model": M, "max_tokens": 2048, "thinking": th, "tools": tools, "messages": q})
    blocks = d.get("content", [])
    tu = [c for c in blocks if c.get("type") == "tool_use"]
    sig = [c.get("signature", "") for c in blocks if c.get("type") == "thinking"]
    if not tu or not sig:
        return f"关思维后仍返回思维块：{'是' if forced else '否'}；未拿到思维签名"
    for c in blocks:
        if c.get("type") == "thinking": c["signature"] = c["signature"][:-12] + "A" * 12
    res = {"role": "user", "content": [{"type": "tool_result", "tool_use_id": tu[0]["id"], "content": "18C"}]}
    s, d, _ = call("/v1/messages", {"model": M, "max_tokens": 1024, "thinking": th, "tools": tools,
                                    "messages": q + [{"role": "assistant", "content": blocks}, res]})
    return (f"关思维后仍返回思维块：{'是' if forced else '否'}；签名格式 {'CAQS… 与官方一致' if sig[0].startswith('CA') else '异常'}；"
            f"篡改签名回传 {'被拒' if s >= 400 else '未被拒（中转可能剥离思维块）'}")


CHECKS = [("连通与延迟", 5, c_connect), ("模型列表", 5, c_models), ("协议字段合规", 10, c_protocol),
          ("基础对话", 5, c_chat), ("计算能力", 10, c_math), ("多次一致性", 10, c_consistency),
          ("隐藏提示注入", 15, c_hidden_prompt), ("系统指令覆盖", 15, c_system_override),
          ("Usage 计数", 15, c_usage), ("工具调用", 10, c_tools)]
INFO = [("流式输出", i_stream), ("思维与签名", i_thinking)]


def run(fn):
    try:
        return fn()
    except Exception as e:
        return (0, f"出错：{e}") if fn.__name__.startswith("c_") else f"出错：{e}"


def main():
    print(f"中转站检测  {BASE}  模型 {M}（约 1–3 分钟）\n", flush=True)
    with cf.ThreadPoolExecutor(6) as ex:
        res = list(ex.map(run, [f for _, _, f in CHECKS] + [f for _, f in INFO]))
    rows, total = [], 0
    for (name, w, _), (r, detail) in zip(CHECKS, res):
        pts = round(w * r)
        total += pts
        rows.append({"check": name, "points": pts, "weight": w, "detail": detail})
        print(f"{'✔' if r == 1 else '✖' if r == 0 else '△'} {name:<8} {pts:>3}/{w:<3} {detail}")
    info = {name: v for (name, _), v in zip(INFO, res[len(CHECKS):])}
    for name, v in info.items():
        print(f"· {name:<8} 参考     {v}")
    grade = "优秀" if total >= 85 else "及格" if total >= 70 else "风险" if total >= 50 else "高危"
    print(f"\n总分 {total}/100  {grade}")
    if ARGS.json:
        with open(ARGS.json, "w") as f:
            json.dump({"base_url": BASE, "model": M, "time": time.strftime("%Y-%m-%dT%H:%M:%S%z"),
                       "score": total, "grade": grade, "checks": rows, "info": info}, f, ensure_ascii=False, indent=2)


main()
