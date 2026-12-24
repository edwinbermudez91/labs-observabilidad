"""Genera los títulos SVG del repositorio a partir de los encabezados Markdown."""
from html import escape, unescape
from pathlib import Path
import re
import textwrap

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "titulos"

ICON = (
    '<path d="M3 17h4l3-9 4 15 3-8h4M3 25h24" '
    'fill="none" stroke="#0b192e" stroke-width="2" '
    'stroke-linecap="round" stroke-linejoin="round"/>'
)


def render(title, label, color, icon=ICON):
    lines = textwrap.wrap(title, width=43, break_long_words=False) or [title]
    # Permitir títulos largos sin cortar palabras, ampliando el lienzo vertical.
    height = 104 if len(lines) == 1 else 104 + 36 * (len(lines) - 1)
    text = "\n".join(
        f'      <text x="127" y="{76 + i * 36}" fill="#fff" font-size="'
        f'{32 if len(line) <= 34 else 27}">{escape(line)}</text>'
        for i, line in enumerate(lines)
    )
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="840" height="{height}" '
        f'viewBox="0 0 840 {height}" role="img" aria-label="{escape(title, quote=True)}">\n'
        '  <defs><linearGradient id="bg"><stop stop-color="#101c33"/>'
        '<stop offset="1" stop-color="#091222"/></linearGradient></defs>\n'
        f'  <rect width="840" height="{height}" rx="15" fill="url(#bg)"/>\n'
        f'  <rect x="22" y="22" width="60" height="60" rx="15" fill="{color}"/>\n'
        f'  <g transform="translate(35 35) scale(1.3)">{icon}</g>\n'
        f'  <rect x="103" y="21" width="2" height="{height - 42}" fill="{color}" opacity=".4"/>\n'
        '  <g font-family="Arial, Helvetica, sans-serif" font-weight="700">\n'
        f'      <text x="128" y="34" fill="{color}" font-size="14" letter-spacing="1.6">'
        f'{escape(label)}</text>\n{text}\n  </g>\n</svg>\n'
    )


def main():
    # Preserve the title and label already authored for each README section.
    for path in sorted(OUT.glob("sec-*.svg")):
        source = path.read_text()
        labels = re.findall(r'<text\b[^>]*>(.*?)</text>', source, re.DOTALL)
        if len(labels) < 2:
            raise ValueError(f"Faltan textos en {path}")
        clean = lambda s: unescape(re.sub(r"<[^>]+>", "", s).strip())
        label, title = map(clean, labels[-2:])
        color = re.search(r'<text\b[^>]*fill="(#[0-9A-Fa-f]{6})"[^>]*font-size="(?:10\.5|14)"', source)
        tint = color.group(1) if color else "#FDBA74"
        path.write_text(render(title, label, tint), encoding="utf-8")

    guides = sorted((ROOT / "documentacion").glob("*.md"))
    guides += [ROOT / "prometheus-linux" / "README.md"]
    for path in guides:
        content = path.read_text(encoding="utf-8")
        match = re.match(r"# (.+)\n", content)
        if not match:
            continue
        title = re.sub(r"`", "", match.group(1))
        label = "LABORATORIO"
        if path.name.startswith("proyecto-"):
            label = "PROYECTO INTEGRADOR"
        elif not re.match(r"\d\d-", path.name) and path.parent.name != "prometheus-linux":
            label = "GUÍA"
        asset = f"guia-{path.stem}.svg"
        if path.parent.name == "prometheus-linux":
            asset = "guia-05-linux.svg"
        (OUT / asset).write_text(render(title, label, "#FDBA74"), encoding="utf-8")
        image = f'\n![{title}](../assets/titulos/{asset})\n'
        if f"../assets/titulos/{asset}" not in content:
            path.write_text(content[:match.end()] + image + content[match.end():], encoding="utf-8")


if __name__ == "__main__":
    main()
