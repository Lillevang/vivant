require "./vivant/ease"
require "./vivant/canvas"
require "./vivant/timeline"
require "./vivant/renderer"

# Small programmatic animations: draw each frame on a `Canvas`, let a
# `Timeline` decide which step of your simulation every frame shows, and hand
# both to `Vivant.render` to get a GIF.
module Vivant
  VERSION = "0.1.0"

  class Error < Exception
  end

  # Renders one frame per `Timeline` frame to *path*. The block receives each
  # `Frame` and returns what to draw for it, normally a `Canvas`.
  #
  # ```
  # timeline = Vivant::Timeline.paced(steps: 900)
  # Vivant.render("out.gif", timeline) do |frame|
  #   Vivant::Canvas.new(400, 200, background: "#111").tap do |canvas|
  #     canvas.text(20, 110, "step #{frame.step + 1}", size: 32, fill: "#eee")
  #   end
  # end
  # ```
  def self.render(path : String | Path, timeline : Timeline, *, fps : Int32 = 25, & : Frame -> _) : Nil
    Renderer.new(fps: fps).render(path) do |sink|
      timeline.each_frame(fps) { |frame| sink << yield frame }
    end
  end
end
