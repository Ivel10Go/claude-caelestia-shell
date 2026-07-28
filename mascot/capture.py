#!/usr/bin/env python3
"""Render docs/mascot.png — every animation sampled across five moments.

The mascot is QML, so this loads the real component in a headless Qt and grabs
the window at set times. Nothing here describes the animations; it only watches
them, which means the picture cannot drift from ClaudeMascot.qml.

Needs PySide6 (`pip install PySide6-Essentials`), which is a docs-only
dependency — the shell itself just needs quickshell.

Usage:
    ./capture.py [outfile]
"""

import os
import sys
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")

from PySide6.QtCore import Qt, QTimer, QUrl  # noqa: E402
from PySide6.QtGui import QColor, QFont, QGuiApplication, QImage, QPainter  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402
from PySide6.QtQuick import QQuickWindow  # noqa: E402

import shiboken6  # noqa: E402

REPO = Path(__file__).resolve().parent.parent
SURFACE = "#1F1E1D"
CORAL = "#D97757"
KRAFT = "#D4A27F"
RULE = "#3A3A37"

CELL = 150
LABEL_W = 110

# Sample times per animation, chosen to land on the beats that read: the top of
# the curl, the far side of a wave, the peak of a jump.
SHOTS = {
    "idle": [0.2, 0.7, 1.2, 1.7, 2.2],
    "think": [0.25, 0.6, 1.0, 1.45, 1.8],
    "curl": [0.35, 0.75, 1.2, 1.7, 2.25],
    "wave": [0.28, 0.45, 0.62, 0.8, 1.3],
    "celebrate": [0.1, 0.3, 0.5, 0.72, 0.95],
    "sleep": [0.5, 1.3, 2.1, 2.9, 3.7],
}

SCENE = """
import QtQuick
import QtQuick.Window
import "file:%(mascot)s"

Window {
    width: %(cell)d
    height: %(cell)d
    visible: true
    color: "%(surface)s"

    ClaudeMascot {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 6

        mascotSize: 104
        markColor: "%(coral)s"
        holeColor: "%(surface)s"
        sparkSource: Qt.resolvedUrl("file:%(spark)s")
        animation: "%(anim)s"
    }
}
"""


def capture(app, scene: Path, times: list[float]) -> list[QImage]:
    """Play one animation and grab the window at each of `times`."""
    engine = QQmlApplicationEngine()
    engine.load(QUrl.fromLocalFile(str(scene)))
    if not engine.rootObjects():
        sys.exit(f"failed to load {scene}")

    window = shiboken6.wrapInstance(shiboken6.getCppPointer(engine.rootObjects()[0])[0], QQuickWindow)
    frames: list[QImage] = []

    for t in times:
        QTimer.singleShot(int(t * 1000), lambda: frames.append(window.grabWindow()))
    QTimer.singleShot(int(max(times) * 1000) + 400, app.quit)
    app.exec()

    del engine
    return frames


def main() -> None:
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else REPO / "docs" / "mascot.png"
    app = QGuiApplication([])
    tmp = Path(os.environ.get("TMPDIR", "/tmp")) / "claude-mascot-capture.qml"

    sheet = QImage(LABEL_W + 5 * CELL, len(SHOTS) * CELL, QImage.Format_ARGB32)
    sheet.fill(QColor(SURFACE))
    painter = QPainter(sheet)
    font = QFont("monospace")
    font.setPixelSize(15)
    painter.setFont(font)

    for row, (anim, times) in enumerate(SHOTS.items()):
        tmp.write_text(SCENE % {
            "mascot": REPO / "shell" / "modules" / "mascot",
            "spark": REPO / "assets" / "claude-spark.svg",
            "surface": SURFACE,
            "coral": CORAL,
            "cell": CELL,
            "anim": anim,
        })

        painter.setPen(QColor(CORAL if row % 2 == 0 else KRAFT))
        painter.drawText(20, row * CELL, LABEL_W - 30, CELL, Qt.AlignVCenter | Qt.AlignLeft, anim)

        for col, frame in enumerate(capture(app, tmp, times)):
            painter.drawImage(LABEL_W + col * CELL, row * CELL, frame)

    painter.setPen(QColor(RULE))
    for row in range(1, len(SHOTS)):
        painter.drawLine(14, row * CELL, sheet.width() - 14, row * CELL)
    painter.end()

    tmp.unlink(missing_ok=True)
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(str(out))
    print(f"wrote {out}")


if __name__ == "__main__":
    main()
