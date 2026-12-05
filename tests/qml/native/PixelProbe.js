// SPDX-FileCopyrightText: 2026 Alex Indigo
// SPDX-License-Identifier: LGPL-3.0-or-later
.pragma library

function scanRow(image, y) {
    const row = []
    for (let x = 0; x < image.width; ++x)
        row.push(image.red(x, y))
    return row
}

function strokes(row) {
    const runs = []
    let stroke = []
    for (const value of row) {
        if (value > 0) {
            stroke.push(value)
        } else if (stroke.length > 0) {
            runs.push(stroke)
            stroke = []
        }
    }
    if (stroke.length > 0)
        runs.push(stroke)
    return runs
}

function centerRow(item, root, image) {
    return Math.floor(item.mapToItem(root, 0, item.height / 2).y * image.height / root.height)
}

function sum(values) {
    let total = 0
    for (const value of values)
        total += value
    return total
}

function maxDiff(a, b, rect) {
    let largest = 0
    for (let y = rect.y; y < rect.y + rect.height; ++y) {
        for (let x = rect.x; x < rect.x + rect.width; ++x) {
            largest = Math.max(largest, Math.abs(a.red(x, y) - b.red(x, y)),
                               Math.abs(a.green(x, y) - b.green(x, y)),
                               Math.abs(a.blue(x, y) - b.blue(x, y)),
                               Math.abs(a.alpha(x, y) - b.alpha(x, y)))
        }
    }
    return largest
}

function stddev(values) {
    const mean = sum(values) / values.length
    return Math.sqrt(sum(values.map(v => (v - mean) ** 2)) / values.length)
}

// Default pigment/tint and lifts, with no edge or adaptive contribution.
function expectedFill(gray) {
    return 0.25 * 255 + 0.75 * Math.min(255, gray + 0.035 * 255)
}
