import QtQuick

Canvas {
    id: scene
    property bool foliageOnly: false
    onFoliageOnlyChanged: requestPaint()
    property bool showSides: true
    property bool planet: false
    property bool dark: true
    property string variant: "night-city"

    onShowSidesChanged: requestPaint()
    onPlanetChanged: requestPaint()
    onVariantChanged: requestPaint()
    onDarkChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function pixel(ctx, color, x, y, w, h) {
        ctx.fillStyle = color
        ctx.fillRect(Math.floor(x), Math.floor(y), w ?? 1, h ?? 1)
    }

    function random(seed) {
        const x = Math.sin(seed * 91.793 + 17.83) * 43758.5453
        return x - Math.floor(x)
    }

    function disk(ctx, cx, cy, radius, palette) {
        for (let y = -radius; y <= radius; ++y) {
            for (let x = -radius; x <= radius; ++x) {
                const distance = x * x + y * y
                if (distance > radius * radius)
                    continue
                const light = x - y * 0.45
                const tone = light > radius * 0.28 ? 2 : light > -radius * 0.38 ? 1 : 0
                pixel(ctx, palette[tone], cx + x, cy + y)
            }
        }
    }

    function glow(ctx, x, y, radius, color) {
        const gradient = ctx.createRadialGradient(x, y, 0, x, y, radius)
        gradient.addColorStop(0, color)
        gradient.addColorStop(1, "transparent")
        ctx.fillStyle = gradient
        ctx.fillRect(x - radius, y - radius, radius * 2, radius * 2)
    }

    function planetArt(ctx) {
        ctx.scale(width / 38, height / 29)
        const orbit = []
        for (let i = 0; i < 96; ++i) {
            const a = i * Math.PI / 48
            const x = Math.cos(a) * 18
            const y = Math.sin(a) * 4.5
            orbit.push({ x: 19 + x * 0.83 + y * 0.55, y: 14 - x * 0.55 + y * 0.83, front: y > 0 })
        }
        for (const p of orbit) {
            if (!p.front)
                pixel(ctx, "#8969e7", p.x, p.y, 2, 1)
        }
        disk(ctx, 19, 14, 9, ["#232357", "#362a88", "#5434bf"])
        for (let n = 0; n < 24; ++n) {
            const x = Math.floor(random(n) * 15) - 7
            const y = Math.floor(random(n + 50) * 15) - 7
            if (x * x + y * y < 58 && x * 0.4 + y < 0)
                pixel(ctx, "#6543d1", 19 + x, 14 + y, 2, 1)
        }
        for (const p of orbit) {
            if (p.front)
                pixel(ctx, "#ab8bf6", p.x, p.y, 2, 1)
        }
        pixel(ctx, "#9568e7", 4, 7, 2, 1)
        pixel(ctx, "#9267dd", 33, 20, 1, 2)
        pixel(ctx, "#704bc7", 6, 23)
    }

    function mountain(ctx, peak, base, half, height, colors, seed) {
        for (let x = Math.max(0, peak - half); x <= Math.min(440, peak + half); ++x) {
            const ratio = Math.abs(x - peak) / half
            const top = Math.floor(base - height * (1 - ratio) + random(seed + Math.floor(x / 2)) * 3)
            const face = x < peak ? 0 : 1
            pixel(ctx, colors[face], x, top, 1, Math.max(1, base - top))
            pixel(ctx, colors[2], x, top, 1, 2)
            for (let y = top + 3; y < base - 3; y += 2) {
                if (random(seed + x * 9.13 + y) > 0.70)
                    pixel(ctx, colors[face === 0 ? 1 : 0], x, y, 1, 2)
            }
        }
    }

    function pine(ctx, x, y, size, color, light) {
        pixel(ctx, color, x, y - size, 1.4, size)
        for (let i = 2; i < size - 2; i += 2) {
            const half = Math.max(1, Math.floor(i * 0.25))
            pixel(ctx, color, x - half, y - size + i, half * 2 + 1, 2)
            if (i % 4 === 0)
                pixel(ctx, light, x - half + 1, y - size + i, half, 1)
        }
    }

    function cabin(ctx) {
        glow(ctx, 22, 159, 17, "rgba(244,105,43,0.23)")
        pixel(ctx, "#17132c", 7, 152, 29, 14)
        pixel(ctx, "#292347", 9, 154, 26, 11)
        pixel(ctx, "#2c1b36", 11, 146, 3, 6)
        for (let y = 0; y < 11; ++y) {
            pixel(ctx, "#222455", 23 - y, 142 + y, y * 2 + 2, 1)
            pixel(ctx, "#463b83", 23 - y, 142 + y, 2, 1)
        }
        for (const x of [10, 15, 23, 29]) {
            pixel(ctx, "#793742", x - 1, 156, 4, 7)
            pixel(ctx, "#f39245", x, 157, 2, 4)
            pixel(ctx, "#ffcc77", x, 157, 1, 2)
        }
        pixel(ctx, "#e88d53", 23, 148, 2, 3)
        pixel(ctx, "#78586e", 8, 166, 29, 2)
    }

    function landscape(ctx) {
        ctx.scale(width / 440, height / 225)
        glow(ctx, 207, 19, 111, dark ? "rgba(48,60,155,0.26)" : "rgba(119,88,200,0.14)")
        glow(ctx, 10, 31, 88, "rgba(107,59,182,0.12)")
        glow(ctx, 241, 225, 110, "rgba(77,41,155,0.16)")
        ctx.globalAlpha = dark ? 1 : 0.32

        if (showSides) {
            for (let i = 0; i < 135; ++i) {
                const x = random(i) * 440
                const y = random(i + 300) * 153
                if (x < 44 || x > 392)
                    pixel(ctx, i % 5 ? "#252b6c" : "#524cc4", x, y, i % 11 ? 1 : 2, 1)
            }

            glow(ctx, 427, 62, 22, "rgba(120,88,255,0.38)")
            disk(ctx, 427, 62, 7, ["#6551a3", "#9974e3", "#d7c4ff"])
            pixel(ctx, "#7662b3", 424, 58, 3, 2)
            pixel(ctx, "#7965bc", 425, 63, 4, 2)
            pixel(ctx, "#ae95ee", 428, 59, 2, 2)

            mountain(ctx, 21, 74, 16, 14, ["#181c56", "#212569", "#33348a"], 7)
            mountain(ctx, 29, 96, 13, 8, ["#182352", "#222b6a", "#333a82"], 13)
            mountain(ctx, 420, 92, 17, 10, ["#201d56", "#242362", "#383581"], 17)
            mountain(ctx, 18, 168, 57, 60, ["#19235a", "#25296d", "#534eb0"], 31)
            mountain(ctx, 31, 168, 46, 42, ["#111e40", "#18234e", "#2d3e83"], 21)
            mountain(ctx, 425, 170, 61, 63, ["#191f57", "#272c6d", "#4e42a5"], 44)
            mountain(ctx, 412, 170, 47, 42, ["#101e42", "#1a244e", "#2e3d80"], 55)

            for (let i = 0; i < 31; ++i) {
                const x = i < 15 ? random(i) * 51 : 388 + random(i) * 54
                pine(ctx, x, 168 + random(i + 300) * 8, 10 + random(i + 90) * 32, "#08152f", "#152343")
            }
            cabin(ctx)
        }

        ctx.fillStyle = "#101936"
        ctx.fillRect(0, 172, 440, 30)
        for (let i = 0; i < 152; ++i) {
            const x = random(i + 310) * 440
            const y = 173 + random(i + 550) * 33
            if (showSides && x < 30 && i % 4 === 0)
                pixel(ctx, i % 3 ? "#a85534" : "#d88044", x, y, 2 + i % 4, 1)
            else if (showSides && x > 410 && i % 3 === 0)
                pixel(ctx, "#4a3095", x, y, 1 + i % 6, 1)
            else if (x < 60 || x > 387)
                pixel(ctx, "#1b2b61", x, y, 2 + i % 7, 1)
        }

        for (let x = 0; x < 440; ++x) {
            const edge = Math.min(1, Math.min(x, 439 - x) / 100)
            const y = Math.floor(197 + edge * 28 + random(Math.floor(x / 4)) * 8)
            pixel(ctx, "#080f25", x, y, 1, Math.max(1, 225 - y))
            if (edge < 0.94 && random(x * 5) > 0.46) {
                const h = 2 + Math.floor(random(x + 20) * 10)
                const color = x % 6 ? "#1b3666" : "#54317f"
                pixel(ctx, color, x, y - h, 1, h)
                pixel(ctx, color, x - 2, y - h - 1, 2, 1)
                pixel(ctx, "#10274b", x + 1, y - h + 3, 2, 1)
            }
        }
        ctx.globalAlpha = 1
    }

    function blossomTree(ctx) {
        for (let y = 117; y < 166; ++y) {
            const t = (y - 117) / 49
            const x = 29 - Math.sin(t * Math.PI * 0.85) * 16
            pixel(ctx, "#21172d", x - 4, y, 5 + 7 * t, 1)
            pixel(ctx, "#604050", x, y, 2.5 + t, 1)
            if (y % 3)
                pixel(ctx, "#9a594c", x + 2, y)
        }
        const crowns = [[4, 107, 14, 17], [22, 105, 24, 20], [45, 111, 19, 19],
                        [63, 118, 15, 14], [17, 122, 21, 14], [37, 124, 17, 13]]
        for (const crown of crowns) {
            const [cx, cy, rx, ry] = crown
            for (let dx = -rx; dx <= rx; dx += 2) {
                for (let dy = -ry; dy <= ry; dy += 2) {
                    const r = random(dx * 39.7 + dy * 89 + cx)
                    const distance = (dx / rx) ** 2 + (dy / ry) ** 2
                    if (distance > 0.68 + r * 0.43)
                        continue
                    const colors = dy < 0 ? ["#473471", "#684485", "#895094", "#aa5d9f"]
                                          : ["#292044", "#46336b", "#654181", "#8c4a8a"]
                    pixel(ctx, colors[Math.floor(r * colors.length)], cx + dx, cy + dy, 2, 2)
                }
            }
        }
        pixel(ctx, "#583849", 51, 134, 4, 32)
        pixel(ctx, "#b77653", 53, 134, 1, 30)
        pixel(ctx, "#8d5744", 47, 137, 29, 3)
        pixel(ctx, "#d78853", 53, 138, 21, 1)
        for (let k = 0; k < 10; ++k)
            pixel(ctx, "#84534a", 55 + k, 149 - k)
        glow(ctx, 73, 153, 17, "rgba(239,126,63,0.30)")
        pixel(ctx, "#9b634b", 72, 140, 1, 10)
        pixel(ctx, "#422839", 68, 147, 10, 12)
        pixel(ctx, "#f7994d", 70, 148, 6, 9)
        pixel(ctx, "#ffe4ab", 71, 150, 4, 5)
        pixel(ctx, "#a35e44", 68, 157, 10, 2)
        for (let n = 0; n < 24; ++n) {
            const x = 20 + random(n + 990) * 81
            const y = 117 + random(n + 581) * 60
            if (x > 65 || y > 132)
                pixel(ctx, n % 4 ? "#8d4d82" : "#be73a9", x, y, 1 + n % 2, 1)
        }
    }

    function lakeside(ctx) {
        ctx.scale(width / 440, height / 225)
        glow(ctx, 223, 29, 150, "rgba(91,67,138,0.18)")
        ctx.globalAlpha = dark ? 1 : 0.31
        for (let n = 0; n < 58; ++n) {
            const x = random(n + 440) * 440
            const y = 17 + random(n + 313) * 124
            if (x < 96 || x > 344 || y < 31)
                pixel(ctx, n % 5 ? "#574478" : "#a183d3", x, y, 1, 1)
        }
        if (showSides) {
            glow(ctx, 383, 44, 24, "rgba(147,117,246,0.46)")
            for (let y = -10; y <= 10; ++y) {
                for (let x = -10; x <= 10; ++x) {
                    if (x * x + y * y > 95 || (x - 5) ** 2 + (y + 3) ** 2 < 69)
                        continue
                    const shades = ["#a887e0", "#cfb6ff", "#e1d0ff"]
                    pixel(ctx, shades[Math.floor(random(x * 13 + y) * shades.length)], 383 + x, 44 + y)
                }
            }
            mountain(ctx, 47, 63, 32, 13, ["#241c47", "#2b2050", "#3b2b67"], 3)
            mountain(ctx, 411, 67, 33, 20, ["#2c2050", "#33245e", "#493374"], 7)
            mountain(ctx, 376, 67, 23, 9, ["#25204a", "#27204c", "#45306b"], 9)
            mountain(ctx, 22, 171, 71, 49, ["#151a3d", "#1b2047", "#292a5a"], 19)
            mountain(ctx, 407, 171, 81, 56, ["#1c2047", "#20254f", "#353467"], 25)
            mountain(ctx, 381, 171, 60, 39, ["#151a3b", "#181d40", "#282851"], 20)
            for (let n = 0; n < 26; ++n) {
                const x = n < 9 ? random(n + 92) * 73 : 343 + random(n + 330) * 96
                pine(ctx, x, 170, 8 + random(n + 7) * 23, "#101731", "#182040")
            }
            ctx.save()
            ctx.translate(425, 3)
            ctx.scale(-1.24, 1)
            cabin(ctx)
            ctx.restore()
            blossomTree(ctx)
        }
        pixel(ctx, "#141830", 0, 171, 440, 54)
        for (let n = 0; n < 229; ++n) {
            const x = random(n + 342) * 440
            const y = 173 + random(n + 560) * 50
            const warm = showSides && (x > 385 && x < 414 || x > 64 && x < 76 && y < 187)
            const shades = warm ? ["#503046", "#764441", "#a8694c", "#cc8a56"]
                                : ["#181d38", "#1d2243", "#242957", "#2e3163"]
            pixel(ctx, shades[n % 4], x, y, 2 + (warm ? n % 7 : n % 18), 1)
        }
        for (let x = 0; x < 440; ++x) {
            const left = Math.max(0, 1 - x / 118)
            const right = Math.max(0, 1 - (440 - x) / 65)
            const edge = Math.max(left, right)
            const y = 226 - edge * (showSides ? 64 : 26) + random(Math.floor(x / 3)) * 5
            if (!edge)
                continue
            if (y >= 225)
                continue
            pixel(ctx, "#10152b", x, y, 1, 225 - y)
            pixel(ctx, "#232a4a", x, y, 1, 2 + random(x) * 5)
            for (let d = 2; d < 225 - y; d += 2) {
                if (random(x * 9 + d * 2) > 0.83)
                    pixel(ctx, "#313457", x, y + d, 2, 2)
            }
            if (random(x * 5) > 0.73)
                pixel(ctx, x % 5 ? "#384454" : "#635150", x, y - 2 - x % 5, 1, 3 + x % 5)
        }
        ctx.globalAlpha = 1
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        ctx.save()
        if (foliageOnly) {
            ctx.scale(width / 440, height / 225)
            for (let x = 0; x < 440; ++x) {
                const edge = Math.min(x, 439 - x)
                if (edge > 130)
                    continue
                const y = 201 + edge / 5 + random(x) * 7
                pixel(ctx, dark ? "#11152b" : "#555471", x, y, 1, Math.max(0, 225 - y))
                if (random(x * 6) > 0.58)
                    pixel(ctx, dark ? "#293764" : "#746d91", x, y - 4 - x % 6, 1, 5 + x % 6)
            }
        } else if (planet)
            planetArt(ctx)
        else if (variant === "lakeside")
            lakeside(ctx)
        else
            landscape(ctx)
        ctx.restore()
    }
}
