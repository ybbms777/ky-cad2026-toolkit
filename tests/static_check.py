"""离线静态检查：编码、括号配平、命令命名、入口里的模块清单。不需要 CAD。

用法：python tests/static_check.py
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOADER = ROOT / "ky-toolkit.lsp"
BOM = b"\xef\xbb\xbf"
failures: list[str] = []


def fail(msg: str) -> None:
    failures.append(msg)
    print("FAIL", msg)


def lisp_code(text: str) -> str:
    """去掉字符串字面量和 ; 注释，只留代码，便于数括号和找 defun。"""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':
            i += 1
            while i < n and text[i] != '"':
                i += 2 if text[i] == "\\" else 1
            if i >= n:
                raise ValueError("字符串没有闭合")
            i += 1
            out.append('""')
        elif c == ";":
            while i < n and text[i] != "\n":
                i += 1
        else:
            out.append(c)
            i += 1
    return "".join(out)


def check_lisp(path: Path) -> list[str]:
    raw = path.read_bytes()
    rel = path.relative_to(ROOT).as_posix()
    if not raw.startswith(BOM):
        fail(f"{rel}: 不是 UTF-8 BOM")
    try:
        text = raw.removeprefix(BOM).decode("utf-8")
    except UnicodeDecodeError as e:
        fail(f"{rel}: 不是合法 UTF-8（{e}）")
        return []
    try:
        code = lisp_code(text)
    except ValueError as e:
        fail(f"{rel}: {e}")
        return []
    depth = 0
    for line_no, line in enumerate(code.splitlines(), 1):
        for ch in line:
            depth += (ch == "(") - (ch == ")")
            if depth < 0:
                fail(f"{rel}:{line_no}: 右括号多余")
                return []
    if depth:
        fail(f"{rel}: 文件末尾还有 {depth} 个左括号未闭合")
    return re.findall(r"\(defun\s+c:([^\s()/]+)", code, flags=re.I)


def main() -> int:
    lisp_files = [LOADER, *sorted((ROOT / "modules").glob("*.lsp"))]
    commands: dict[str, str] = {}
    for path in lisp_files:
        for cmd in check_lisp(path):
            name = cmd.upper()
            if not name.startswith("KY"):
                fail(f"{path.name}: 命令 {cmd} 没有 KY 前缀，可能覆盖 CAD 原生命令")
            if name in commands:
                fail(f"命令 {name} 在 {commands[name]} 和 {path.name} 里重复定义")
            commands[name] = path.name

    loader = LOADER.read_bytes().removeprefix(BOM).decode("utf-8")
    listed = re.search(r"\(setq ky:modules '\(([^)]*)\)\)", loader)
    names = re.findall(r'"([^"]+)"', listed.group(1)) if listed else []
    on_disk = sorted(p.stem for p in (ROOT / "modules").glob("*.lsp"))
    if sorted(names) != on_disk:
        fail(f"ky-toolkit.lsp 的模块清单 {names} 与 modules/ 目录 {on_disk} 不一致")
    advertised = set(re.findall(r"KY[A-Z]+", re.search(r'ky:commands "([^"]*)"', loader).group(1)))
    defined = set(commands) - {"KYKITCHECK"}
    if advertised != defined:
        fail(f"KYKITCHECK 列出的命令 {sorted(advertised)} 与实际定义 {sorted(defined)} 不一致")

    for path in [*ROOT.glob("*.ps1"), *(ROOT / "tests").glob("*.ps1")]:
        if not path.read_bytes().startswith(BOM):
            fail(f"{path.name}: PowerShell 脚本必须是 UTF-8 BOM（5.1 按 ANSI 读无 BOM 文件，中文会乱）")
    for path in ROOT.glob("*.cmd"):
        raw = path.read_bytes()
        if raw.startswith(BOM) or b"\n" in raw.replace(b"\r\n", b""):
            fail(f"{path.name}: .cmd 必须是 GBK 无 BOM、CRLF 换行")
        try:
            raw.decode("gbk")
        except UnicodeDecodeError:
            fail(f"{path.name}: 不是 GBK 编码")

    print(f"检查 {len(lisp_files)} 个 LISP 文件，命令 {len(commands)} 个：{', '.join(sorted(commands))}")
    print("TOTAL FAILED", len(failures))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
