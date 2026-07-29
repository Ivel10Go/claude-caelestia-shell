pragma ComponentBehavior: Bound

import QtQuick

// The Claude Code mark as a rigged, animated mascot.
//
// The sprites in assets/shimeji are baked images — one file per pose. This is
// the same creature, but drawn live from its own geometry, so every part is a
// property something can animate: the body can squash, the side nubs swing up
// like arms, each pair of legs lifts on its own, the eyes open, shift and
// squint.
//
// Animations are timelines over those rig properties rather than flipbooks.
// Each one is a SequentialAnimation with eased beats and deliberate holds —
// the dumbbell hangs at the top of the curl, the mascot sits still for a moment
// before the next rep — which is what keeps the motion from reading as a loop.
//
//     ClaudeMascot {
//         mascotSize: 44
//         animation: busy ? "curl" : "idle"
//     }
//
// Geometry is the mark's own 24x24 space, scaled by `u`. The rectangles are the
// ones in assets/claude-code.svg, so with `playing: false` the mascot is exactly
// the static mark — anywhere the logo appears can become the mascot without
// changing how it looks at rest.
Item {
    id: root

    // ── public API ───────────────────────────────────────────────────────────
    property real mascotSize: 48
    // idle | think | curl | wave | celebrate | sleep | walk | lookUp | dangle | layDown
    property string animation: "idle"
    property bool playing: true
    property color markColor: "#D97757"
    // Eyes and mouth are knocked out of the body, so they have to match
    // whatever the mascot sits on.
    property color holeColor: "#1F1E1D"
    property url sparkSource: Qt.resolvedUrl("../../assets/claude-spark.svg")

    // Emitted when a one-shot animation (wave, celebrate) reaches its end.
    signal finished(string name)

    // ── rig ──────────────────────────────────────────────────────────────────
    // Everything below is in mark units and gets reset between animations.
    property real bodyDy: 0        // whole creature up/down
    property real squash: 0        // positive flattens, negative stretches
    property real tilt: 0          // degrees, around the centre
    property real eyeOpen: 1       // 1 open, 0 shut
    property real eyeDx: 0         // glancing left/right
    property real eyeDy: 0         // looking up/down
    property real mouth: 0         // width of the mouth notch, 0 hides it
    property real armLift: 0       // nubs up/down, negative is up
    property real armAngle: 0      // nubs rotated about their inner edge
    property real armLen: 3        // how far the nubs reach out from the body
    // The legs lift in pairs, the same split the walk sprites use.
    property real legLiftA: 0      // outer legs
    property real legLiftB: 0      // inner legs
    property real legLen: 3
    property real weightY: 20      // dumbbell, 20 is resting on the floor
    property real weightOpacity: 0
    property real weightTilt: 0
    property real sparkOpacity: 0
    property real sparkScale: 1

    readonly property real u: mascotSize / 24

    function resetRig(): void {
        bodyDy = 0;
        squash = 0;
        tilt = 0;
        eyeOpen = 1;
        eyeDx = 0;
        eyeDy = 0;
        mouth = 0;
        armLift = 0;
        armAngle = 0;
        armLen = 3;
        legLiftA = 0;
        legLiftB = 0;
        legLen = 3;
        weightY = 20;
        weightOpacity = 0;
        weightTilt = 0;
        sparkOpacity = 0;
        sparkScale = 1;
    }

    implicitWidth: mascotSize
    implicitHeight: mascotSize

    // Switching animations snaps back to the neutral pose; each timeline states
    // the pose it starts from, so nothing is left half-curled.
    onAnimationChanged: resetRig()
    onPlayingChanged: if (!playing)
        resetRig()

    Item {
        id: rig

        anchors.fill: parent

        transform: Rotation {
            origin.x: rig.width / 2
            origin.y: rig.height / 2
            angle: root.tilt
        }

        // ── legs ────────────────────────────────────────────────────────────
        Repeater {
            model: [
                {
                    x: 4.487,
                    inner: false
                },
                {
                    x: 7.488,
                    inner: true
                },
                {
                    x: 15,
                    inner: true
                },
                {
                    x: 18,
                    inner: false
                }
            ]

            Rectangle {
                id: leg

                required property var modelData

                readonly property real lift: modelData.inner ? root.legLiftB : root.legLiftA

                x: modelData.x * root.u
                y: (17 + root.bodyDy + leg.lift) * root.u
                width: 1.49 * root.u
                height: Math.max(0.6, root.legLen - leg.lift) * root.u
                color: root.markColor
            }
        }

        // ── body ────────────────────────────────────────────────────────────
        Rectangle {
            x: 3 * root.u
            y: (5 + root.bodyDy + root.squash) * root.u
            width: 18 * root.u
            height: (12 - root.squash) * root.u
            color: root.markColor
        }

        // ── side nubs, doubling as arms ─────────────────────────────────────
        // They grow out of the body rather than moving away from it, so a raised
        // arm still reads as one at 22px: `armLen` is the mark's own nub at 3.
        Repeater {
            model: [-1, 1]

            Rectangle {
                id: nub

                required property int modelData

                x: (modelData < 0 ? 3 - root.armLen : 21) * root.u
                y: (10.95 + root.bodyDy + root.squash * 0.5 + root.armLift) * root.u
                width: root.armLen * root.u
                height: 3.1 * root.u
                color: root.markColor

                // Pivot on the edge that meets the body, so the free end swings.
                transform: Rotation {
                    origin.x: nub.modelData < 0 ? nub.width : 0
                    origin.y: nub.height / 2
                    angle: root.armAngle * nub.modelData
                }
            }
        }

        // ── eyes, knocked out of the body ───────────────────────────────────
        Repeater {
            model: [6, 16.51]

            Rectangle {
                required property real modelData

                x: (modelData + root.eyeDx) * root.u
                y: (8.1 + root.bodyDy + root.squash + root.eyeDy + 2.85 * (1 - root.eyeOpen) / 2) * root.u
                width: 1.49 * root.u
                height: Math.max(0.35, 2.85 * root.eyeOpen) * root.u
                color: root.holeColor
            }
        }

        Rectangle {
            visible: root.mouth > 0.01
            x: (12 - root.mouth / 2) * root.u
            y: (12.15 + root.bodyDy + root.squash + root.eyeDy) * root.u
            width: root.mouth * root.u
            height: 1.1 * root.u
            color: root.holeColor
        }

        // ── the dumbbell ────────────────────────────────────────────────────
        Item {
            id: weight

            x: 0
            y: root.weightY * root.u
            width: rig.width
            height: 4 * root.u
            opacity: root.weightOpacity
            visible: opacity > 0.01

            transform: Rotation {
                origin.x: weight.width / 2
                origin.y: weight.height / 2
                angle: root.weightTilt
            }

            Rectangle {
                x: 4.6 * root.u
                y: 1.4 * root.u
                width: 14.8 * root.u
                height: 1.2 * root.u
                color: root.markColor
            }

            Repeater {
                model: [2, 19.4]

                Rectangle {
                    required property real modelData

                    x: modelData * root.u
                    width: 2.6 * root.u
                    height: 4 * root.u
                    color: root.markColor
                }
            }
        }
    }

    // ── the spark, orbiting overhead while Claude thinks ────────────────────
    Image {
        id: spark

        source: root.sparkSource
        sourceSize.width: Math.round(root.mascotSize * 0.34)
        sourceSize.height: Math.round(root.mascotSize * 0.34)
        smooth: true

        x: root.mascotSize * 0.64
        y: (root.bodyDy - 1.8) * root.u
        opacity: root.sparkOpacity
        visible: opacity > 0.01
        scale: root.sparkScale

        RotationAnimator on rotation {
            running: spark.visible
            loops: Animation.Infinite
            from: 0
            to: 360
            duration: 2600
        }
    }

    // ── zzz, drifting up while it sleeps ────────────────────────────────────
    Text {
        id: snore

        text: "z"
        color: root.markColor
        font.pixelSize: Math.round(root.mascotSize * 0.24)
        x: root.mascotSize * 0.68
        opacity: 0

        SequentialAnimation {
            running: root.playing && root.animation === "sleep"
            loops: Animation.Infinite

            ParallelAnimation {
                NumberAnimation {
                    target: snore
                    property: "y"
                    from: root.mascotSize * 0.12
                    to: -root.mascotSize * 0.22
                    duration: 2200
                    easing.type: Easing.OutQuad
                }
                SequentialAnimation {
                    NumberAnimation {
                        target: snore
                        property: "opacity"
                        from: 0
                        to: 0.85
                        duration: 700
                    }
                    NumberAnimation {
                        target: snore
                        property: "opacity"
                        to: 0
                        duration: 1500
                    }
                }
            }
            PauseAnimation {
                duration: 900
            }
        }
    }

    // ── blinking, on its own clock so it never lands on the beat ────────────
    Timer {
        running: root.playing && (root.animation === "idle" || root.animation === "think" || root.animation === "walk" || root.animation === "lookUp" || root.animation === "dangle")
        interval: 2400
        repeat: true
        onTriggered: {
            blink.restart();
            interval = 1800 + Math.random() * 3800;
        }
    }

    SequentialAnimation {
        id: blink

        NumberAnimation {
            target: root
            property: "eyeOpen"
            to: 0.06
            duration: 70
            easing.type: Easing.InQuad
        }
        NumberAnimation {
            target: root
            property: "eyeOpen"
            to: 1
            duration: 100
            easing.type: Easing.OutQuad
        }
    }

    // ── idle: just breathing ────────────────────────────────────────────────
    SequentialAnimation {
        running: root.playing && root.animation === "idle"
        loops: Animation.Infinite

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "bodyDy"
                from: 0.15
                to: -0.35
                duration: 900
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "squash"
                from: 0.25
                to: -0.2
                duration: 900
                easing.type: Easing.InOutSine
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: 0.15
                duration: 1100
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "squash"
                to: 0.25
                duration: 1100
                easing.type: Easing.InOutSine
            }
        }
    }

    // ── think: glancing about with the spark overhead ───────────────────────
    // Two timelines in parallel — the look and the bob run at different lengths
    // on purpose, so the pair never quite repeats.
    SequentialAnimation {
        running: root.playing && root.animation === "think"
        loops: Animation.Infinite

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "eyeDx"
                from: 0
                to: -0.85
                duration: 320
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "tilt"
                from: 0
                to: -5
                duration: 320
                easing.type: Easing.OutQuad
            }
        }
        PauseAnimation {
            duration: 340
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "eyeDx"
                to: 0.85
                duration: 380
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "tilt"
                to: 5
                duration: 380
                easing.type: Easing.OutQuad
            }
        }
        PauseAnimation {
            duration: 420
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "eyeDx"
                to: 0
                duration: 260
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: root
                property: "tilt"
                to: 0
                duration: 260
                easing.type: Easing.InOutQuad
            }
        }
        PauseAnimation {
            duration: 200
        }
    }

    SequentialAnimation {
        running: root.playing && root.animation === "think"
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "bodyDy"
            from: 0
            to: -0.55
            duration: 520
            easing.type: Easing.OutSine
        }
        NumberAnimation {
            target: root
            property: "bodyDy"
            to: 0
            duration: 620
            easing.type: Easing.InOutSine
        }
    }

    // an impatient tap on the inner pair of feet, on its own clock again
    SequentialAnimation {
        running: root.playing && root.animation === "think"
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "legLiftB"
            from: 0
            to: 1.1
            duration: 130
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: root
            property: "legLiftB"
            to: 0
            duration: 110
            easing.type: Easing.InQuad
        }
        PauseAnimation {
            duration: 480
        }
    }

    SequentialAnimation {
        running: root.playing && root.animation === "think"
        loops: Animation.Infinite

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "sparkOpacity"
                from: 0.25
                to: 1
                duration: 700
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "sparkScale"
                from: 0.82
                to: 1.06
                duration: 700
                easing.type: Easing.InOutSine
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "sparkOpacity"
                to: 0.25
                duration: 800
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "sparkScale"
                to: 0.82
                duration: 800
                easing.type: Easing.InOutSine
            }
        }
    }

    // ── curl: one rep with the dumbbell ─────────────────────────────────────
    // The beats are uneven on purpose: the lift is fast, the top is held, the
    // way down is slower than the way up, and there is a long rest before the
    // next rep.
    SequentialAnimation {
        running: root.playing && root.animation === "curl"
        loops: Animation.Infinite

        // reach down for it
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "bodyDy"
                from: 0
                to: 0.9
                duration: 260
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "squash"
                from: 0
                to: 1.3
                duration: 260
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "armLift"
                from: 0
                to: 1.1
                duration: 260
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "eyeDy"
                from: 0
                to: 0.5
                duration: 260
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "weightOpacity"
                from: 0
                to: 1
                duration: 120
            }
            NumberAnimation {
                target: root
                property: "weightY"
                from: 21
                to: 20
                duration: 260
                easing.type: Easing.OutQuad
            }
            // a shuffle of the feet as it sets itself
            NumberAnimation {
                target: root
                property: "legLiftA"
                from: 0
                to: 0.7
                duration: 260
                easing.type: Easing.OutQuad
            }
        }
        // grip
        PauseAnimation {
            duration: 160
        }
        // heave it overhead
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "weightY"
                to: 0.3
                duration: 420
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "armLift"
                to: -5.5
                duration: 420
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "armAngle"
                to: -70
                duration: 420
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "armLen"
                from: 3
                to: 4.8
                duration: 420
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: -0.7
                duration: 420
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "squash"
                to: -0.9
                duration: 420
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "eyeOpen"
                to: 0.4
                duration: 300
            }
            NumberAnimation {
                target: root
                property: "eyeDy"
                to: -0.4
                duration: 420
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "legLen"
                to: 3.6
                duration: 420
                easing.type: Easing.OutQuad
            }
        }
        // the hold at the top — the whole rep reads off this pause
        ParallelAnimation {
            SequentialAnimation {
                NumberAnimation {
                    target: root
                    property: "weightTilt"
                    to: 2.2
                    duration: 220
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    target: root
                    property: "weightTilt"
                    to: -1.6
                    duration: 260
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    target: root
                    property: "weightTilt"
                    to: 0
                    duration: 180
                    easing.type: Easing.InOutSine
                }
            }
            SequentialAnimation {
                NumberAnimation {
                    target: root
                    property: "bodyDy"
                    to: -0.35
                    duration: 330
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    target: root
                    property: "bodyDy"
                    to: -0.7
                    duration: 330
                    easing.type: Easing.InOutSine
                }
            }
        }
        // and back down, slower than it went up
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "weightY"
                to: 20
                duration: 520
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: root
                property: "armLift"
                to: 0.6
                duration: 520
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: root
                property: "armAngle"
                to: 0
                duration: 520
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: root
                property: "armLen"
                to: 3
                duration: 520
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: 0.5
                duration: 520
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: root
                property: "squash"
                to: 0.8
                duration: 520
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: root
                property: "legLen"
                to: 3
                duration: 520
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: root
                property: "eyeOpen"
                to: 1
                duration: 400
            }
            NumberAnimation {
                target: root
                property: "eyeDy"
                to: 0
                duration: 520
                easing.type: Easing.InOutQuad
            }
        }
        // let go and settle
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "weightOpacity"
                to: 0
                duration: 200
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: 0
                duration: 460
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "squash"
                to: 0
                duration: 460
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "armLift"
                to: 0
                duration: 460
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "legLiftA"
                to: 0
                duration: 460
                easing.type: Easing.OutBack
            }
        }
        // breather before the next one
        PauseAnimation {
            duration: 620
        }
    }

    // ── wave: a hello, then back to neutral ─────────────────────────────────
    SequentialAnimation {
        id: waveAnim

        running: root.playing && root.animation === "wave"

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "armAngle"
                from: 0
                to: -40
                duration: 240
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "armLift"
                from: 0
                to: -4.6
                duration: 240
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "armLen"
                from: 3
                to: 4.9
                duration: 240
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "tilt"
                from: 0
                to: 4
                duration: 240
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "mouth"
                from: 0
                to: 2.6
                duration: 240
            }
        }
        SequentialAnimation {
            loops: 3

            NumberAnimation {
                target: root
                property: "armAngle"
                to: -88
                duration: 170
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "armAngle"
                to: -34
                duration: 170
                easing.type: Easing.InOutSine
            }
        }
        PauseAnimation {
            duration: 140
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "armAngle"
                to: 0
                duration: 320
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "armLift"
                to: 0
                duration: 320
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "armLen"
                to: 3
                duration: 320
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "tilt"
                to: 0
                duration: 320
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "mouth"
                to: 0
                duration: 260
            }
        }

        onFinished: root.finished("wave")
    }

    // ── celebrate: anticipate, jump, land, wobble ───────────────────────────
    SequentialAnimation {
        id: celebrateAnim

        running: root.playing && root.animation === "celebrate"

        // crouch
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "squash"
                from: 0
                to: 1.8
                duration: 150
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                from: 0
                to: 0.9
                duration: 150
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "legLen"
                from: 3
                to: 1.9
                duration: 150
                easing.type: Easing.OutQuad
            }
        }
        // up
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: -4.4
                duration: 300
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "squash"
                to: -1.4
                duration: 300
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "legLen"
                to: 1.4
                duration: 300
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "armAngle"
                to: -72
                duration: 300
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "armLift"
                to: -5
                duration: 300
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "armLen"
                from: 3
                to: 4.6
                duration: 300
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "eyeOpen"
                to: 0.42
                duration: 220
            }
            NumberAnimation {
                target: root
                property: "mouth"
                to: 3.2
                duration: 220
            }
        }
        // hang
        PauseAnimation {
            duration: 130
        }
        // down
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: 0.4
                duration: 210
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: root
                property: "legLen"
                to: 3
                duration: 210
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: root
                property: "armAngle"
                to: 0
                duration: 260
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: root
                property: "armLift"
                to: 0
                duration: 260
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: root
                property: "armLen"
                to: 3
                duration: 260
                easing.type: Easing.InQuad
            }
        }
        // landing squash, then a springy settle
        NumberAnimation {
            target: root
            property: "squash"
            to: 1.9
            duration: 90
            easing.type: Easing.OutQuad
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "squash"
                to: 0
                duration: 760
                easing.type: Easing.OutElastic
                easing.amplitude: 1.1
                easing.period: 0.36
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: 0
                duration: 520
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: root
                property: "eyeOpen"
                to: 1
                duration: 320
            }
            NumberAnimation {
                target: root
                property: "mouth"
                to: 0
                duration: 320
            }
        }

        onFinished: root.finished("celebrate")
    }

    // ── walk: a bouncy waddle, alternating leg pairs ─────────────────────────
    SequentialAnimation {
        running: root.playing && root.animation === "walk"
        loops: Animation.Infinite

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "legLiftA"
                to: 1.3
                duration: 150
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: -0.5
                duration: 150
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "tilt"
                to: -3
                duration: 150
                easing.type: Easing.OutQuad
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "legLiftA"
                to: 0
                duration: 150
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: root
                property: "legLiftB"
                to: 1.3
                duration: 150
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: 0.15
                duration: 150
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: root
                property: "tilt"
                to: 3
                duration: 150
                easing.type: Easing.OutQuad
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "legLiftB"
                to: 0
                duration: 150
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: 0
                duration: 150
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: root
                property: "tilt"
                to: 0
                duration: 150
                easing.type: Easing.InOutQuad
            }
        }
    }

    // ── lookUp: pauses to glance skyward, still breathing ────────────────────
    SequentialAnimation {
        running: root.playing && root.animation === "lookUp"
        loops: Animation.Infinite

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "bodyDy"
                from: 0.15
                to: -0.35
                duration: 900
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "eyeDy"
                to: -0.9
                duration: 900
                easing.type: Easing.InOutSine
            }
        }
        NumberAnimation {
            target: root
            property: "bodyDy"
            to: 0.15
            duration: 1100
            easing.type: Easing.InOutSine
        }
    }

    // ── dangle: hangs loosely by the scruff, swinging ────────────────────────
    SequentialAnimation {
        running: root.playing && root.animation === "dangle"
        loops: Animation.Infinite

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "tilt"
                from: 0
                to: -12
                duration: 480
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "legLen"
                from: 3
                to: 4.4
                duration: 480
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "legLiftA"
                from: 0
                to: 0.6
                duration: 480
                easing.type: Easing.InOutSine
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "tilt"
                to: 10
                duration: 560
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "legLiftA"
                to: 0
                duration: 560
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "legLiftB"
                to: 0.6
                duration: 560
                easing.type: Easing.InOutSine
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "tilt"
                to: 0
                duration: 420
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "legLiftB"
                to: 0
                duration: 420
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "legLen"
                to: 3
                duration: 420
                easing.type: Easing.InOutSine
            }
        }
    }

    // ── layDown: flattened out, resting but not asleep ──────────────────────
    SequentialAnimation {
        running: root.playing && root.animation === "layDown"
        loops: Animation.Infinite

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "squash"
                from: 2
                to: 2.4
                duration: 1500
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                from: 1.4
                to: 1.7
                duration: 1500
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "legLen"
                to: 1.2
                duration: 500
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "eyeOpen"
                to: 0.5
                duration: 500
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "squash"
                to: 2
                duration: 1700
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: 1.4
                duration: 1700
                easing.type: Easing.InOutSine
            }
        }
    }

    // ── sleep: shut eyes, long slow breathing ───────────────────────────────
    SequentialAnimation {
        running: root.playing && root.animation === "sleep"
        loops: Animation.Infinite

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "eyeOpen"
                to: 0.09
                duration: 320
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: root
                property: "squash"
                from: 2.2
                to: 3
                duration: 1600
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                from: 1.6
                to: 2.1
                duration: 1600
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "legLen"
                to: 1.3
                duration: 600
                easing.type: Easing.InOutSine
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "squash"
                to: 2.2
                duration: 1800
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "bodyDy"
                to: 1.6
                duration: 1800
                easing.type: Easing.InOutSine
            }
        }
    }
}
