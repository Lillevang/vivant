# A dot crossing the screen while a counter runs: slow, a blur, slow again.
# Run with: crystal run examples/countdown.cr
require "../src/vivant"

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

puts "wrote countdown.gif"
