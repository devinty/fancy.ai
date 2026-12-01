import QtQuick

Canvas {
    id: glyph

    required property int destination
    required property color ink

    implicitWidth: 18
    implicitHeight: 18
    onInkChanged: requestPaint()
    onDestinationChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        ctx.save()
        ctx.scale(width / 18, height / 18)
        ctx.strokeStyle = ink
        ctx.lineWidth = 1.45
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        ctx.beginPath()

        switch (destination) {
        case 0:
            ctx.rect(3.5, 2.5, 11, 13)
            ctx.moveTo(6.5, 6.5)
            ctx.lineTo(11.5, 6.5)
            ctx.moveTo(6.5, 9.5)
            ctx.lineTo(11.5, 9.5)
            break
        case 1:
            ctx.moveTo(2.5, 6)
            ctx.lineTo(9, 3)
            ctx.lineTo(15.5, 6)
            ctx.lineTo(9, 9)
            ctx.closePath()
            ctx.moveTo(2.5, 9.5)
            ctx.lineTo(9, 12.5)
            ctx.lineTo(15.5, 9.5)
            ctx.moveTo(2.5, 13)
            ctx.lineTo(9, 16)
            ctx.lineTo(15.5, 13)
            break
        case 2:
            ctx.arc(9, 10, 5.5, 0, 2 * Math.PI)
            ctx.moveTo(7, 2)
            ctx.lineTo(11, 2)
            ctx.moveTo(9, 7)
            ctx.lineTo(9, 10)
            ctx.lineTo(11.5, 10)
            break
        case 4:
            ctx.rect(3, 3, 5, 5)
            ctx.rect(10, 3, 5, 5)
            ctx.rect(3, 10, 5, 5)
            ctx.rect(10, 10, 5, 5)
            break
        case 5:
            ctx.moveTo(3, 11)
            ctx.lineTo(3, 15)
            ctx.lineTo(15, 15)
            ctx.lineTo(15, 11)
            ctx.moveTo(9, 2)
            ctx.lineTo(9, 11)
            ctx.moveTo(6, 8)
            ctx.lineTo(9, 11)
            ctx.lineTo(12, 8)
            break
        case 6:
            ctx.arc(9, 9.5, 5.5, -0.7, 4.35)
            ctx.moveTo(6.9, 4.4)
            ctx.lineTo(10.5, 4.4)
            ctx.lineTo(10.5, 1)
            break
        case 7:
            ctx.moveTo(3, 5)
            ctx.lineTo(15, 5)
            ctx.moveTo(6, 5)
            ctx.lineTo(6, 3)
            ctx.lineTo(12, 3)
            ctx.lineTo(12, 5)
            ctx.moveTo(5, 7)
            ctx.lineTo(6, 15)
            ctx.lineTo(12, 15)
            ctx.lineTo(13, 7)
            break
        case 8:
            ctx.moveTo(9, 2)
            ctx.lineTo(10.8, 7.2)
            ctx.lineTo(16, 9)
            ctx.lineTo(10.8, 10.8)
            ctx.lineTo(9, 16)
            ctx.lineTo(7.2, 10.8)
            ctx.lineTo(2, 9)
            ctx.lineTo(7.2, 7.2)
            ctx.closePath()
            break
        case 9:
            ctx.moveTo(3, 11)
            ctx.lineTo(3, 15)
            ctx.lineTo(15, 15)
            ctx.lineTo(15, 11)
            ctx.moveTo(9, 12)
            ctx.lineTo(9, 2)
            ctx.moveTo(6, 5)
            ctx.lineTo(9, 2)
            ctx.lineTo(12, 5)
            break
        case 10:
            ctx.arc(9, 10, 5.5, 0, 2 * Math.PI)
            ctx.moveTo(7, 2)
            ctx.lineTo(11, 2)
            ctx.moveTo(9, 10)
            ctx.lineTo(11.5, 7.5)
            ctx.moveTo(13, 5)
            ctx.lineTo(14.4, 3.6)
            break
        case 11:
            ctx.moveTo(9, 3)
            ctx.lineTo(9, 15)
            ctx.moveTo(3, 9)
            ctx.lineTo(15, 9)
            break
        case 12:
            ctx.rect(3, 3, 12, 12)
            ctx.rect(6, 3, 6, 4)
            ctx.rect(6, 10, 6, 5)
            break
        case 13:
            ctx.moveTo(3, 15)
            ctx.lineTo(4, 11)
            ctx.lineTo(12.5, 2.5)
            ctx.lineTo(15.5, 5.5)
            ctx.lineTo(7, 14)
            ctx.closePath()
            break
        case 14:
            ctx.moveTo(5.5, 3)
            ctx.lineTo(15, 9)
            ctx.lineTo(5.5, 15)
            ctx.closePath()
            break
        case 15:
            for (let i = 0; i < 3; ++i) {
                const y = 4 + 5 * i
                const x = i === 1 ? 11 : 6
                ctx.moveTo(2.5, y)
                ctx.lineTo(x - 1.5, y)
                ctx.moveTo(x + 1.5, y)
                ctx.lineTo(15.5, y)
                ctx.moveTo(x + 1.5, y)
                ctx.arc(x, y, 1.5, 0, 2 * Math.PI)
            }
            break
        case 16:
            ctx.moveTo(3, 9)
            ctx.lineTo(7, 13)
            ctx.lineTo(15, 5)
            break
        case 17:
            ctx.arc(7.5, 7.5, 4.5, 0, 2 * Math.PI)
            ctx.moveTo(11, 11)
            ctx.lineTo(15, 15)
            break
        case 18:
            ctx.arc(9, 9, 3.1, 0, 2 * Math.PI)
            for (let i = 0; i < 8; ++i) {
                const angle = i * Math.PI / 4
                ctx.moveTo(9 + Math.cos(angle) * 5.6, 9 + Math.sin(angle) * 5.6)
                ctx.lineTo(9 + Math.cos(angle) * 7.5, 9 + Math.sin(angle) * 7.5)
            }
            break
        case 19:
            ctx.moveTo(10.5, 3)
            ctx.quadraticCurveTo(2, 2, 2.5, 10)
            ctx.quadraticCurveTo(3.5, 17, 11, 15.5)
            ctx.quadraticCurveTo(14.5, 15, 15.5, 11)
            ctx.quadraticCurveTo(8, 12.5, 10.5, 3)
            break
        case 20:
            ctx.moveTo(4, 16)
            ctx.lineTo(4, 3)
            ctx.lineTo(14.5, 3)
            ctx.lineTo(12, 6)
            ctx.lineTo(14.5, 9)
            ctx.lineTo(4, 9)
            break
        case 21:
        case 22: {
            const direction = destination === 21 ? -1 : 1
            ctx.moveTo(9 + 6 * direction, 9)
            ctx.lineTo(9 - 6 * direction, 9)
            ctx.moveTo(9 + direction, 4)
            ctx.lineTo(9 + 6 * direction, 9)
            ctx.lineTo(9 + direction, 14)
            break
        }
        case 23:
            ctx.moveTo(4, 4)
            ctx.lineTo(14, 14)
            ctx.moveTo(14, 4)
            ctx.lineTo(4, 14)
            break
        case 24:
            ctx.moveTo(2.5, 8)
            ctx.lineTo(9, 2.5)
            ctx.lineTo(15.5, 8)
            ctx.moveTo(4, 7)
            ctx.lineTo(4, 15.5)
            ctx.lineTo(7.5, 15.5)
            ctx.lineTo(7.5, 11)
            ctx.lineTo(10.5, 11)
            ctx.lineTo(10.5, 15.5)
            ctx.lineTo(14, 15.5)
            ctx.lineTo(14, 7)
            break
        case 25:
            ctx.moveTo(3, 12.5)
            ctx.lineTo(4.5, 11)
            ctx.lineTo(4.5, 7)
            ctx.bezierCurveTo(4.5, 1.5, 13.5, 1.5, 13.5, 7)
            ctx.lineTo(13.5, 11)
            ctx.lineTo(15, 12.5)
            ctx.closePath()
            ctx.moveTo(7.5, 15)
            ctx.quadraticCurveTo(9, 17, 10.5, 15)
            break
        case 26:
            ctx.arc(8, 10, 5.5, 0, 2 * Math.PI)
            ctx.moveTo(10.6, 10)
            ctx.arc(8, 10, 2.6, 0, 2 * Math.PI)
            ctx.moveTo(8, 10)
            ctx.lineTo(15, 3)
            ctx.moveTo(11.5, 3)
            ctx.lineTo(15, 3)
            ctx.lineTo(15, 6.5)
            break
        case 27:
            ctx.arc(9, 9, 6, -2.55, 3)
            ctx.moveTo(1.5, 4.5)
            ctx.lineTo(4, 6.3)
            ctx.lineTo(5, 3)
            ctx.moveTo(9, 5.5)
            ctx.lineTo(9, 9)
            ctx.lineTo(12, 11)
            break
        case 28:
            ctx.arc(9, 9, 6.5, 0, 2 * Math.PI)
            ctx.moveTo(5.5, 9)
            ctx.lineTo(8, 11.5)
            ctx.lineTo(12.5, 6.5)
            break
        case 29:
            ctx.fillStyle = ink
            for (const x of [4, 9, 14]) {
                ctx.beginPath()
                ctx.arc(x, 9, 1.4, 0, 2 * Math.PI)
                ctx.fill()
            }
            ctx.beginPath()
            break
        case 30:
            ctx.rect(3, 5, 12, 10)
            ctx.moveTo(3, 8)
            ctx.lineTo(15, 8)
            ctx.moveTo(6, 3)
            ctx.lineTo(6, 6)
            ctx.moveTo(12, 3)
            ctx.lineTo(12, 6)
            break
        case 31:
            ctx.moveTo(9, 5)
            ctx.quadraticCurveTo(6, 2, 2, 4)
            ctx.lineTo(2, 14)
            ctx.quadraticCurveTo(6, 12.5, 9, 15)
            ctx.quadraticCurveTo(12, 12.5, 16, 14)
            ctx.lineTo(16, 4)
            ctx.quadraticCurveTo(12, 2, 9, 5)
            ctx.lineTo(9, 15)
            break
        case 32:
            ctx.arc(9, 9, 5.5, 0, 2 * Math.PI)
            break
        case 33:
            for (let i = 0; i <= 32; ++i) {
                const angle = i * Math.PI / 16
                const radius = i % 4 < 2 ? 7.5 : 6
                const x = 9 + radius * Math.cos(angle)
                const y = 9 + radius * Math.sin(angle)
                if (i === 0) ctx.moveTo(x, y)
                else ctx.lineTo(x, y)
            }
            ctx.closePath()
            ctx.moveTo(11.5, 9)
            ctx.arc(9, 9, 2.5, 0, 2 * Math.PI)
            break
        case 34:
            ctx.rect(3, 5, 12, 10.5)
            ctx.moveTo(6, 2.5)
            ctx.lineTo(6, 6)
            ctx.moveTo(12, 2.5)
            ctx.lineTo(12, 6)
            ctx.moveTo(6, 10.5)
            ctx.lineTo(8, 12.5)
            ctx.lineTo(12, 8.5)
            break
        case 35:
            ctx.rect(4, 4.5, 10, 11)
            ctx.rect(6.5, 2.5, 5, 3.5)
            ctx.moveTo(6.5, 10)
            ctx.lineTo(8.5, 12)
            ctx.lineTo(11.5, 8.5)
            break
        case 36:
            ctx.moveTo(5.5, 3)
            ctx.lineTo(12.5, 3)
            ctx.lineTo(12.5, 7)
            ctx.quadraticCurveTo(12, 10, 9, 10.5)
            ctx.quadraticCurveTo(6, 10, 5.5, 7)
            ctx.closePath()
            ctx.moveTo(5.5, 5)
            ctx.lineTo(2.5, 5)
            ctx.quadraticCurveTo(2.5, 8, 6, 8)
            ctx.moveTo(12.5, 5)
            ctx.lineTo(15.5, 5)
            ctx.quadraticCurveTo(15.5, 8, 12, 8)
            ctx.moveTo(9, 11)
            ctx.lineTo(9, 15)
            ctx.moveTo(5.5, 15)
            ctx.lineTo(12.5, 15)
            break
        case 37:
            ctx.arc(9, 9, 7, 0, 2 * Math.PI)
            for (let i = 0; i < 10; ++i) {
                const angle = -Math.PI / 2 + i * Math.PI / 5
                const r = i % 2 ? 1.8 : 4
                const x = 9 + r * Math.cos(angle)
                const y = 9 + r * Math.sin(angle)
                if (i === 0) ctx.moveTo(x, y)
                else ctx.lineTo(x, y)
            }
            ctx.closePath()
            break
        case 38:
            ctx.moveTo(1, 7)
            ctx.lineTo(9, 3)
            ctx.lineTo(17, 7)
            ctx.lineTo(9, 11)
            ctx.closePath()
            ctx.moveTo(4.5, 9)
            ctx.lineTo(4.5, 12.5)
            ctx.quadraticCurveTo(9, 16, 13.5, 12.5)
            ctx.lineTo(13.5, 9)
            ctx.moveTo(17, 7)
            ctx.lineTo(17, 12)
            break
        case 39:
            ctx.moveTo(9, 2.5)
            ctx.lineTo(15, 5)
            ctx.lineTo(15, 10)
            ctx.quadraticCurveTo(14, 14, 9, 16)
            ctx.quadraticCurveTo(4, 14, 3, 10)
            ctx.lineTo(3, 5)
            ctx.closePath()
            ctx.moveTo(6.5, 9)
            ctx.lineTo(8.5, 11)
            ctx.lineTo(11.5, 7.5)
            break
        case 40:
            ctx.ellipse(5.5, 4.5, 7, 11)
            for (const y of [7, 10, 13]) {
                ctx.moveTo(5, y)
                ctx.lineTo(2, y - 1)
                ctx.moveTo(13, y)
                ctx.lineTo(16, y - 1)
            }
            ctx.moveTo(7, 5)
            ctx.lineTo(5, 2)
            ctx.moveTo(11, 5)
            ctx.lineTo(13, 2)
            break
        case 41:
            ctx.arc(9, 9, 2.2, 0, Math.PI * 2)
            for (let i = 0; i < 3; ++i) {
                const a = i * 2 * Math.PI / 3 - Math.PI / 2
                const x = 9 + 4.8 * Math.cos(a)
                const y = 9 + 4.8 * Math.sin(a)
                ctx.moveTo(x + 3, y)
                ctx.arc(x, y, 3, 0, Math.PI * 2)
            }
            break
        case 42:
            ctx.moveTo(3, 4.5)
            ctx.lineTo(8, 9)
            ctx.lineTo(3, 13.5)
            ctx.moveTo(10, 14)
            ctx.lineTo(15, 14)
            break
        case 43:
            ctx.moveTo(10, 1.8)
            ctx.lineTo(3.8, 10)
            ctx.lineTo(8, 10)
            ctx.lineTo(7, 16)
            ctx.lineTo(14.5, 7.8)
            ctx.lineTo(10, 7.8)
            ctx.closePath()
            break
        case 44:
            ctx.moveTo(4, 2.5)
            ctx.lineTo(14, 2.5)
            ctx.lineTo(14, 15.5)
            ctx.lineTo(9, 12.5)
            ctx.lineTo(4, 15.5)
            ctx.closePath()
            break
        case 45:
            ctx.moveTo(9, 2)
            ctx.quadraticCurveTo(12, 5, 11, 8)
            ctx.lineTo(14, 6)
            ctx.quadraticCurveTo(18, 16, 9, 16)
            ctx.quadraticCurveTo(1.5, 16, 4, 8)
            ctx.lineTo(6.5, 10)
            ctx.quadraticCurveTo(9, 5, 9, 2)
            break
        case 46:
            ctx.moveTo(2, 3)
            ctx.lineTo(16, 3)
            ctx.lineTo(11, 9)
            ctx.lineTo(11, 14)
            ctx.lineTo(7.5, 16)
            ctx.lineTo(7.5, 9)
            ctx.closePath()
            break
        case 47:
            for (let i = 0; i < 3; ++i) {
                const y = 4 + i * 5
                ctx.moveTo(2.5, y)
                ctx.lineTo(4, y)
                ctx.moveTo(7, y)
                ctx.lineTo(15.5, y)
            }
            break
        case 48:
            ctx.moveTo(7, 3)
            ctx.quadraticCurveTo(4, 3, 4, 5)
            ctx.lineTo(4, 7)
            ctx.lineTo(2, 9)
            ctx.lineTo(4, 11)
            ctx.lineTo(4, 13)
            ctx.quadraticCurveTo(4, 15, 7, 15)
            ctx.moveTo(11, 3)
            ctx.quadraticCurveTo(14, 3, 14, 5)
            ctx.lineTo(14, 7)
            ctx.lineTo(16, 9)
            ctx.lineTo(14, 11)
            ctx.lineTo(14, 13)
            ctx.quadraticCurveTo(14, 15, 11, 15)
            break
        case 49:
            ctx.rect(6, 6, 9, 9)
            ctx.moveTo(3, 12)
            ctx.lineTo(3, 3)
            ctx.lineTo(12, 3)
            break
        case 50:
            ctx.rect(5, 3, 2.5, 12)
            ctx.rect(10.5, 3, 2.5, 12)
            break
        case 51:
            for (let i = 0; i < 10; ++i) {
                const angle = -Math.PI / 2 + i * Math.PI / 5
                const radius = i % 2 ? 3.3 : 7
                const x = 9 + Math.cos(angle) * radius
                const y = 9 + Math.sin(angle) * radius
                if (i === 0) ctx.moveTo(x, y)
                else ctx.lineTo(x, y)
            }
            ctx.closePath()
            break
        case 52:
            ctx.arc(9, 9, 7, 0, 2 * Math.PI)
            ctx.moveTo(9, 6)
            ctx.lineTo(9, 6.1)
            ctx.moveTo(9, 8.5)
            ctx.lineTo(9, 12.5)
            break
        case 53:
            for (const point of [[4, 9], [14, 4], [14, 14]]) {
                ctx.moveTo(point[0] + 2, point[1])
                ctx.arc(point[0], point[1], 2, 0, 2 * Math.PI)
            }
            ctx.moveTo(6, 8)
            ctx.lineTo(12, 5)
            ctx.moveTo(6, 10)
            ctx.lineTo(12, 13)
            break
        case 54:
            ctx.moveTo(7, 11)
            ctx.lineTo(11, 7)
            ctx.moveTo(6, 9)
            ctx.lineTo(4, 11)
            ctx.quadraticCurveTo(1, 14, 4.5, 16)
            ctx.quadraticCurveTo(6.5, 17, 9, 14)
            ctx.lineTo(10, 13)
            ctx.moveTo(8, 5)
            ctx.lineTo(10, 3)
            ctx.quadraticCurveTo(13, 0, 15, 3)
            ctx.quadraticCurveTo(17, 5.5, 14, 8)
            ctx.lineTo(12, 10)
            break
        case 55:
            ctx.arc(7.5, 7.5, 5, 0, 2 * Math.PI)
            ctx.moveTo(11.2, 11.2)
            ctx.lineTo(16, 16)
            break
        case 56:
            ctx.moveTo(3, 13)
            ctx.lineTo(5, 10.5)
            ctx.lineTo(5, 7)
            ctx.quadraticCurveTo(5, 3, 9, 3)
            ctx.quadraticCurveTo(13, 3, 13, 7)
            ctx.lineTo(13, 10.5)
            ctx.lineTo(15, 13)
            ctx.closePath()
            ctx.moveTo(7.5, 15)
            ctx.quadraticCurveTo(9, 17, 10.5, 15)
            ctx.moveTo(9, 1.5)
            ctx.lineTo(9, 3)
            break
        case 3:
            ctx.moveTo(3, 3.5)
            ctx.lineTo(3, 15)
            ctx.lineTo(15.5, 15)
            ctx.moveTo(6.5, 12)
            ctx.lineTo(6.5, 9)
            ctx.moveTo(10, 12)
            ctx.lineTo(10, 5)
            ctx.moveTo(13.5, 12)
            ctx.lineTo(13.5, 7.5)
            break
        }

        ctx.stroke()
        ctx.restore()
    }
}
