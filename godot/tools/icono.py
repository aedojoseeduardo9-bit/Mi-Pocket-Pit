#!/usr/bin/env python3
"""Pocket Pip — arma el ícono con los renders de Pip (scripts/retrato.gd, vía tools/icono.sh).

Uso: python3 godot/tools/icono.py <carpeta_render> [carpeta_vista_previa]

Escribe:
  docs/play/icono_512.png            ícono de Google Play (cuadrado completo; Google redondea las esquinas)
  godot/icono/icono_192.png          ícono antiguo de Android (esquinas redondeadas)
  godot/icono/icono_512.png          ícono del proyecto
  godot/icono/frente_432.png         ícono adaptable: Pip (capa de adelante, fondo transparente)
  godot/icono/fondo_432.png          ícono adaptable: fondo
  godot/icono/mono_432.png           ícono temático (Android 13+): silueta de Pip
  docs/play/grafico_1024x500.png     gráfico destacado de Google Play
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
POSE = "icono_alegre.png"

# colores
CIELO_CENTRO = (168, 236, 255)
CIELO_MEDIO = (86, 186, 250)
CIELO_BORDE = (36, 104, 214)
SOMBRA = (14, 48, 120)


def _mezcla(a, b, t):
    t = np.clip(t, 0.0, 1.0)[..., None]
    return np.array(a, np.float32) * (1 - t) + np.array(b, np.float32) * t


def fondo(n: int, cx=0.5, cy=0.44, rayos=True, alto=None, destellos=None) -> Image.Image:
    """Cielo celeste con brillo al centro, rayos de sol suaves y destellos (n = ancho en píxeles)."""
    h = alto or n
    y, x = np.mgrid[0:h, 0:n].astype(np.float32) / n
    d = np.hypot(x - cx, y - cy) / 0.72
    col = np.where((d < 0.55)[..., None], _mezcla(CIELO_CENTRO, CIELO_MEDIO, d / 0.55),
                   _mezcla(CIELO_MEDIO, CIELO_BORDE, (d - 0.55) / 0.45))
    if rayos:
        ang = np.arctan2(y - cy, x - cx)
        k = 14
        onda = 0.5 + 0.5 * np.cos(ang * k + 0.35)
        franja = np.clip((onda - 0.45) / 0.1, 0, 1)
        fuerza = 0.16 * np.clip(d / 0.25, 0, 1) * np.clip(1.25 - d, 0, 1)
        col = col + (255 - col) * (franja * fuerza)[..., None]
    # halo cálido detrás de la cabeza
    halo = np.exp(-((d / 0.42) ** 2)) * 0.32
    col = col + (np.array([255, 250, 228], np.float32) - col) * halo[..., None]
    # viñeta suave en las esquinas
    v = np.clip((np.hypot(x - 0.5, y - h / n / 2) - 0.5) / 0.3, 0, 1) * 0.18
    col = col * (1 - v[..., None])
    img = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    capa = Image.new("RGBA", (n, h), (0, 0, 0, 0))
    for (px, py, r, a) in destellos or [(0.17, 0.2, 0.062, 1.0), (0.85, 0.15, 0.042, 0.9), (0.9, 0.5, 0.028, 0.75),
                                        (0.1, 0.5, 0.03, 0.7), (0.74, 0.3, 0.018, 0.6), (0.27, 0.08, 0.02, 0.6)]:
        _destello(capa, px * n, py * n, r * n, a)
    return Image.alpha_composite(img, capa)


def _destello(capa: Image.Image, x: float, y: float, r: float, a: float) -> None:
    """Estrellita de 4 puntas con brillo."""
    n, h = capa.size
    s = Image.new("L", (n, h), 0)
    dr = ImageDraw.Draw(s)
    pts = []
    for i in range(8):
        ang = i * math.pi / 4 - math.pi / 2
        rr = r if i % 2 == 0 else r * 0.22
        pts.append((x + math.cos(ang) * rr, y + math.sin(ang) * rr))
    dr.polygon(pts, fill=int(255 * a))
    brillo = Image.new("L", (n, h), 0)
    ImageDraw.Draw(brillo).ellipse([x - r * 0.55, y - r * 0.55, x + r * 0.55, y + r * 0.55], fill=int(150 * a))
    brillo = brillo.filter(ImageFilter.GaussianBlur(r * 0.35))
    alfa = ImageChops.lighter(s, brillo)
    color = Image.new("RGBA", (n, h), (255, 251, 222, 0))
    color.putalpha(alfa)
    capa.alpha_composite(color)


def pip_recortado(ruta: str) -> Image.Image:
    im = Image.open(ruta).convert("RGBA")
    # el render viene con el color "premultiplicado" en los bordes: se corrige para que no queden halos oscuros
    a = np.asarray(im).astype(np.float32)
    al = a[..., 3:4] / 255.0
    rgb = np.where(al > 0.004, a[..., :3] / np.maximum(al, 1e-3), 0)
    a[..., :3] = np.clip(rgb, 0, 255)
    im = Image.fromarray(a.astype(np.uint8), "RGBA")
    return im.crop(im.getbbox())


def pip_en(n: int, pip: Image.Image, ancho: float, cx: float, top: float, sombra=True,
           borde=True, abajo=1.03, alto=None) -> Image.Image:
    """Capa transparente n×n con Pip escalado a `ancho` (fracción de n), centrado en cx, con las orejas en `top`.
    El render termina cortado (la bufanda): ese corte se baja hasta `abajo` para que no se vea."""
    f = ancho * n / pip.size[0]
    p = pip.resize((round(pip.size[0] * f), round(pip.size[1] * f)), Image.LANCZOS)
    h = alto or n
    capa = Image.new("RGBA", (n, h), (0, 0, 0, 0))
    x0 = round(cx * n - p.size[0] / 2)
    y0 = max(round(top * h), round(abajo * h) - p.size[1])
    silueta = Image.new("L", (n, h), 0)
    silueta.paste(p.getchannel("A"), (x0, y0))
    if sombra:
        sm = silueta.filter(ImageFilter.GaussianBlur(n * 0.022))
        bajada = Image.new("L", (n, h), 0)
        bajada.paste(sm, (0, round(n * 0.018)))
        sm = bajada
        s = Image.new("RGBA", (n, h), SOMBRA + (0,))
        s.putalpha(sm.point(lambda v: int(v * 0.42)))
        capa.alpha_composite(s)
    if borde:
        # contorno blanco suave (estilo calcomanía): se lee mejor en tamaños chicos
        g = silueta.filter(ImageFilter.MaxFilter(_impar(n * 0.012)))
        g = g.filter(ImageFilter.GaussianBlur(n * 0.003))
        b = Image.new("RGBA", (n, h), (255, 255, 255, 0))
        b.putalpha(g.point(lambda v: int(v * 0.95)))
        capa.alpha_composite(b)
    capa.alpha_composite(p, (max(0, x0), max(0, y0)), (max(0, -x0), max(0, -y0)))
    return capa


def _impar(v: float) -> int:
    k = max(3, int(round(v)))
    return k if k % 2 else k + 1


def esquinas(img: Image.Image, radio: float) -> Image.Image:
    n = img.size[0]
    m = Image.new("L", (n * 4, n * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, n * 4 - 1, n * 4 - 1], radius=radio * n * 4, fill=255)
    m = m.resize((n, n), Image.LANCZOS)
    out = img.copy()
    out.putalpha(ImageChops.multiply(img.getchannel("A"), m))
    return out


def silueta_mono(pip_capa: Image.Image) -> Image.Image:
    """Silueta blanca de Pip con los ojos y la nariz calados (ícono temático de Android 13+)."""
    a = np.asarray(pip_capa).astype(np.float32)
    lum = (a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11) / 255.0
    oscuro = np.clip((0.33 - lum) / 0.12, 0, 1)
    alfa = a[..., 3] / 255.0 * (1 - oscuro)
    out = np.zeros_like(a)
    out[..., :3] = 255
    out[..., 3] = np.clip(alfa * 255, 0, 255)
    img = Image.fromarray(out.astype(np.uint8), "RGBA")
    return img


def main() -> None:
    render = sys.argv[1]
    vista = sys.argv[2] if len(sys.argv) > 2 else None
    pip = pip_recortado(os.path.join(render, POSE))
    os.makedirs(os.path.join(RAIZ, "godot", "icono"), exist_ok=True)
    G = 1024    # se arma al doble y se achica (bordes finos)

    # ícono completo (Google Play y proyecto): Pip grande, la bufanda sale por abajo
    full = fondo(G)
    full.alpha_composite(pip_en(G, pip, 0.68, 0.5, 0.1))
    play = full.convert("RGB").resize((512, 512), Image.LANCZOS)
    play.save(os.path.join(RAIZ, "docs", "play", "icono_512.png"), optimize=True)
    full.resize((512, 512), Image.LANCZOS).save(os.path.join(RAIZ, "godot", "icono", "icono_512.png"), optimize=True)
    esquinas(full, 0.22).resize((192, 192), Image.LANCZOS).save(
        os.path.join(RAIZ, "godot", "icono", "icono_192.png"), optimize=True)

    # ícono adaptable (108 dp; se ven los 72 dp del centro y lo seguro son 66 dp):
    # Pip ocupa el centro y la bufanda sigue más allá del borde visible
    A = 864
    frente = pip_en(A, pip, 0.47, 0.5, 0.245, abajo=0.9)
    frente.resize((432, 432), Image.LANCZOS).save(os.path.join(RAIZ, "godot", "icono", "frente_432.png"), optimize=True)
    fondo(A, cy=0.47).convert("RGB").resize((432, 432), Image.LANCZOS).save(
        os.path.join(RAIZ, "godot", "icono", "fondo_432.png"), optimize=True)
    mono = silueta_mono(pip_en(A, pip, 0.47, 0.5, 0.245, sombra=False, borde=False, abajo=0.9))
    mono.resize((432, 432), Image.LANCZOS).save(os.path.join(RAIZ, "godot", "icono", "mono_432.png"), optimize=True)

    grafico(pip)
    if vista:
        vista_previa(vista)


def _texto(lienzo: Image.Image, xy, txt: str, tam: int, peso: str, color, sombra=SOMBRA, contorno=0):
    f = ImageFont.truetype(os.path.join(RAIZ, "godot", "fonts", "Fredoka.ttf"), tam)
    f.set_variation_by_name(peso)
    n, h = lienzo.size
    sm = Image.new("L", (n, h), 0)
    ImageDraw.Draw(sm).text(xy, txt, font=f, fill=255, stroke_width=contorno)
    sm2 = Image.new("L", (n, h), 0)
    sm2.paste(sm.filter(ImageFilter.GaussianBlur(tam * 0.06)), (0, round(tam * 0.06)))
    s = Image.new("RGBA", (n, h), sombra + (0,))
    s.putalpha(sm2.point(lambda v: int(v * 0.45)))
    lienzo.alpha_composite(s)
    ImageDraw.Draw(lienzo).text(xy, txt, font=f, fill=color, stroke_width=contorno, stroke_fill=color)
    return f.getbbox(txt, stroke_width=contorno)


def grafico(pip: Image.Image) -> None:
    """Gráfico destacado de Google Play (1024×500), con el mismo cielo y Pip del ícono."""
    W, H = 2048, 1000
    g = fondo(W, cx=0.74, cy=0.36, alto=H, destellos=[(0.06, 0.14, 0.03, 0.9), (0.52, 0.12, 0.024, 0.8),
                                                         (0.95, 0.1, 0.022, 0.8), (0.93, 0.36, 0.016, 0.6),
                                                         (0.47, 0.42, 0.014, 0.6), (0.04, 0.42, 0.012, 0.5)])
    g.alpha_composite(pip_en(W, pip, 0.31, 0.75, 0.05, alto=H, abajo=1.03))
    x = 120
    _texto(g, (x, 250), "Pocket Pip", 220, b"Bold", (255, 255, 255), contorno=4)
    _texto(g, (x + 8, 520), "Tu ardilla virtual", 92, b"SemiBold", (255, 255, 255))
    # pastilla naranja
    f = ImageFont.truetype(os.path.join(RAIZ, "godot", "fonts", "Fredoka.ttf"), 76)
    f.set_variation_by_name(b"SemiBold")
    txt = "Sin anuncios, nunca"
    bb = f.getbbox(txt)
    pw, ph = bb[2] + 110, 140
    py = 680
    sombra = Image.new("L", (W, H), 0)
    ImageDraw.Draw(sombra).rounded_rectangle([x, py + 12, x + pw, py + 12 + ph], radius=ph / 2, fill=110)
    s = Image.new("RGBA", (W, H), SOMBRA + (0,))
    s.putalpha(sombra.filter(ImageFilter.GaussianBlur(14)))
    g.alpha_composite(s)
    d = ImageDraw.Draw(g)
    d.rounded_rectangle([x, py, x + pw, py + ph], radius=ph / 2, fill=(255, 138, 42))
    d.rounded_rectangle([x + 6, py + 6, x + pw - 6, py + ph * 0.5], radius=ph / 2 - 6, fill=(255, 163, 82))
    d.text((x + 55, py + ph / 2), txt, font=f, fill=(255, 255, 255), anchor="lm")
    g.convert("RGB").resize((1024, 500), Image.LANCZOS).save(
        os.path.join(RAIZ, "docs", "play", "grafico_1024x500.png"), optimize=True)


def vista_previa(dest: str) -> None:
    """Cómo se ve en el teléfono: círculo, cuadrado redondeado y tamaños chicos, sobre un fondo de pantalla."""
    ic = os.path.join(RAIZ, "godot", "icono")
    fr = Image.open(os.path.join(ic, "frente_432.png")).convert("RGBA")
    fo = Image.open(os.path.join(ic, "fondo_432.png")).convert("RGBA")
    mo = Image.open(os.path.join(ic, "mono_432.png")).convert("RGBA")
    adapt = Image.alpha_composite(fo, fr).crop((72, 72, 360, 360))   # los 72 dp visibles
    W, H = 1200, 760
    lienzo = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    grad = _mezcla((44, 40, 92), (210, 120, 140), y / H)
    lienzo = Image.fromarray(grad.astype(np.uint8), "RGB").convert("RGBA")

    def poner(img, x0, y0, lado, forma):
        im = img.resize((lado, lado), Image.LANCZOS)
        m = Image.new("L", (lado * 4, lado * 4), 0)
        d = ImageDraw.Draw(m)
        if forma == "circulo":
            d.ellipse([0, 0, lado * 4 - 1, lado * 4 - 1], fill=255)
        elif forma == "redondo":
            d.rounded_rectangle([0, 0, lado * 4 - 1, lado * 4 - 1], radius=lado * 4 * 0.28, fill=255)
        else:
            d.rectangle([0, 0, lado * 4, lado * 4], fill=255)
        m = m.resize((lado, lado), Image.LANCZOS)
        im.putalpha(ImageChops.multiply(im.getchannel("A"), m))
        lienzo.alpha_composite(im, (x0, y0))

    play = Image.open(os.path.join(RAIZ, "docs", "play", "icono_512.png")).convert("RGBA")
    poner(play, 30, 30, 300, "redondo")
    poner(adapt, 360, 30, 300, "circulo")
    poner(adapt, 690, 30, 300, "redondo")
    tema = Image.new("RGBA", mo.size, (40, 52, 70, 255))
    tema.alpha_composite(Image.composite(Image.new("RGBA", mo.size, (190, 220, 255, 255)),
                                         Image.new("RGBA", mo.size, (0, 0, 0, 0)), mo.getchannel("A")))
    poner(tema.crop((72, 72, 360, 360)), 1020, 30, 150, "circulo")
    x = 30
    for lado in [144, 96, 72, 48]:
        poner(adapt, x, 400, lado, "circulo")
        poner(adapt, x, 400 + lado + 20, lado, "redondo")
        x += lado + 40
    x += 20
    for lado in [144, 96, 48]:
        poner(play, x, 400, lado, "redondo")
        x += lado + 40
    lienzo.convert("RGB").save(dest)


if __name__ == "__main__":
    main()
