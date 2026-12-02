"""Genera el logo de la app: QR estilizado + check de asistencia sobre guinda."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

SALIDA = Path(sys.argv[1])
SALIDA.mkdir(parents=True, exist_ok=True)

GUINDA = (140, 29, 47, 255)       # #8C1D2F, color semilla del tema
GUINDA_OSC = (104, 18, 33, 255)
BLANCO = (255, 255, 255, 255)
DORADO = (242, 183, 5, 255)       # acento
SS = 4                            # supersampling para bordes suaves
N = 1024 * SS


def dibujar_marca(d: ImageDraw.ImageDraw, cx: float, cy: float, escala: float) -> None:
    """Dibuja el QR + check centrado en (cx, cy). escala=1 -> ocupa ~600 px de 1024."""
    u = 600 * SS * escala / 21  # el QR mide 21 módulos
    x0, y0 = cx - 10.5 * u, cy - 10.5 * u

    # Tarjeta blanca del QR
    r = 2.2 * u
    d.rounded_rectangle([x0 - 1.6 * u, y0 - 1.6 * u, x0 + 22.6 * u, y0 + 22.6 * u], radius=r * 1.6, fill=BLANCO)

    def modulo(i, j, w=1, h=1, color=GUINDA):
        d.rounded_rectangle([x0 + i * u, y0 + j * u, x0 + (i + w) * u, y0 + (j + h) * u], radius=u * 0.28, fill=color)

    # Tres patrones de posición (esquinas del QR)
    for (i, j) in [(0, 0), (14, 0), (0, 14)]:
        d.rounded_rectangle([x0 + i * u, y0 + j * u, x0 + (i + 7) * u, y0 + (j + 7) * u], radius=u * 1.6, fill=GUINDA)
        d.rounded_rectangle([x0 + (i + 1) * u, y0 + (j + 1) * u, x0 + (i + 6) * u, y0 + (j + 6) * u], radius=u * 1.1, fill=BLANCO)
        d.rounded_rectangle([x0 + (i + 2) * u, y0 + (j + 2) * u, x0 + (i + 5) * u, y0 + (j + 5) * u], radius=u * 0.7, fill=GUINDA)

    # Módulos de datos (patrón fijo, fuera de la zona del check)
    datos = [
        (8, 0), (10, 0), (9, 1), (11, 2), (8, 3), (10, 4), (12, 4), (9, 5), (11, 6),
        (0, 8), (2, 8), (4, 8), (6, 9), (1, 10), (3, 11), (5, 12), (0, 12),
        (8, 8), (9, 9), (11, 8), (12, 10), (8, 11), (10, 12), (8, 13),
        (14, 8), (16, 8), (18, 9), (20, 8), (15, 10),
        (8, 15), (9, 17), (10, 19), (8, 20), (10, 15),
    ]
    for (i, j) in datos:
        modulo(i, j)

    # Check dorado en la esquina inferior derecha (asistencia confirmada)
    ccx, ccy, cr = x0 + 17.6 * u, y0 + 17.6 * u, 5.4 * u
    d.ellipse([ccx - cr - 0.9 * u, ccy - cr - 0.9 * u, ccx + cr + 0.9 * u, ccy + cr + 0.9 * u], fill=BLANCO)
    d.ellipse([ccx - cr, ccy - cr, ccx + cr, ccy + cr], fill=DORADO)
    puntos = [(ccx - 2.6 * u, ccy + 0.1 * u), (ccx - 0.7 * u, ccy + 2.1 * u), (ccx + 2.9 * u, ccy - 2.0 * u)]
    d.line(puntos, fill=GUINDA_OSC, width=int(1.25 * u), joint="curve")
    for p in (puntos[0], puntos[2]):
        rr = 0.62 * u
        d.ellipse([p[0] - rr, p[1] - rr, p[0] + rr, p[1] + rr], fill=GUINDA_OSC)


def guardar(img: Image.Image, nombre: str) -> None:
    img.resize((1024, 1024), Image.LANCZOS).save(SALIDA / nombre)
    print("generado", SALIDA / nombre)


# 1) Logo con esquinas redondeadas (dentro de la app y en el certificado PDF)
img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rounded_rectangle([0, 0, N - 1, N - 1], radius=N * 0.22, fill=GUINDA)
dibujar_marca(d, N / 2, N / 2, 1.0)
guardar(img, "logo.png")

# 2) Ícono cuadrado sin transparencia (iOS, web y Android antiguos)
img = Image.new("RGBA", (N, N), GUINDA)
dibujar_marca(ImageDraw.Draw(img), N / 2, N / 2, 1.0)
guardar(img.convert("RGB").convert("RGBA"), "icono_launcher.png")

# 3) Primer plano del ícono adaptativo de Android (zona segura ~66 % central)
img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
dibujar_marca(ImageDraw.Draw(img), N / 2, N / 2, 0.66)
guardar(img, "icono_foreground.png")
