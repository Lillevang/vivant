# Vivant

`Vivant` is a small Crystal shard for programmatic animations: draw each frame
as SVG, pace the frames on a timeline, and render the result to a GIF. It was
written to visualise Advent of Code solutions, where a simulation runs for
hundreds of steps and you want the first few slow enough to follow, the middle
as a blur, and the last few slow again.

## The name

A *tableau vivant* ("living picture") is a staged scene brought to life, which
is what this shard produces: you describe a scene, and it becomes a moving
picture. `tableau` on its own was the first idea, but that name is thoroughly
taken, so the shard is named after the other half.

## Requirements

- Crystal 1.21 or newer
- `ffmpeg` built with librsvg (check with `ffmpeg -decoders | grep librsvg`)

## Installation

The shard is not published yet, so depend on a local checkout in your
`shard.yml`:

```yaml
dependencies:
  vivant:
    path: ../vivant
```

Run `shards install`

## Usage

```crystal
require "vivant"

STEPS = 300
timeline = Vivant::Timeline.paced(STEPS, head: 5, tail: 3, blur: 7.0, hold: 1.5)

Vivant.render("countdown.gif", timeline) do |frame|
  canvas = Vivant::Canvas.new(480, 160, background: "#111318")
  x = Vivant.lerp(30, 450, (frame.step + Vivant.ease(frame.progress)) / STEPS)
  canvas.line(30, 110, 450, 110, stroke: "#3a3f47", stroke_width: 2)
  canvas.circle(x, 110, 9, fill: "#ffc53d")
  canvas.text(30, 60, "step #{frame.step + 1} / #{STEPS}", size: 28, fill: "#e6e8eb")
  canvas
end
```

There are three pieces:

- `Vivant::Canvas` builds one frame: `rect`, `circle`, `line`, `polygon` and
  `text`, drawn in call order. `viewport` gives a region of the frame its own
  coordinate system and clips to it, for drawing a map in its own units or a
  zoomed-in view of part of one.
- `Vivant::Timeline` says how long each step of your simulation is on screen.
  `Timeline.paced` gives the slow-blur-slow shape; `Timeline.even` gives every
  step the same time; `Timeline.new` takes any list of per-step durations.
  `weighted` stretches individual steps of any of these, for steps that have
  more to show than the rest.
  Each `Frame` it produces carries the `step` in progress and the `progress`
  (0 to 1) through that step.
- `Vivant.render` calls your block once per frame and writes the animation.
  The format follows the extension: `.gif`, or anything else ffmpeg knows,
  such as `.mp4`.

`Vivant.ease`, `Vivant.lerp` and `Vivant.phase` help with motion inside a step.

Steps shorter than one frame are skipped rather than drawn, so your block must
be able to draw any step directly instead of relying on having seen the
previous one.

## Development

Run tests with: `crystal spec`

## License

Released under the MIT License. See LICENSE for details.
