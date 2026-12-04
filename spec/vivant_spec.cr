require "./spec_helper"

describe Vivant do
  describe ".ease" do
    it "is fixed at both ends and the middle, and clamps outside 0..1" do
      Vivant.ease(0).should eq(0.0)
      Vivant.ease(0.5).should eq(0.5)
      Vivant.ease(1).should eq(1.0)
      Vivant.ease(-3).should eq(0.0)
      Vivant.ease(7).should eq(1.0)
    end
  end

  describe ".phase" do
    it "maps a sub-range onto 0..1" do
      Vivant.phase(0.3, 0.0, 0.6).should eq(0.5)
      Vivant.phase(0.9, 0.0, 0.6).should eq(1.0)
      Vivant.phase(0.5, 0.7, 1.0).should eq(0.0)
    end
  end

  describe ".lerp" do
    it "interpolates" do
      Vivant.lerp(10, 20, 0.25).should eq(12.5)
    end
  end
end

describe Vivant::Canvas do
  it "produces an SVG document with shapes in call order" do
    canvas = Vivant::Canvas.new(200, 100, background: "#111")
    canvas.rect(1, 2, 3, 4, fill: "red", radius: 5).circle(10, 10, 2.126, fill: "blue")
    svg = canvas.to_s

    svg.should start_with(%(<svg xmlns="http://www.w3.org/2000/svg" width="200" height="100" viewBox="0 0 200 100">))
    svg.should end_with("</svg>\n")
    svg.should contain(%(<rect x="0" y="0" width="200" height="100" fill="#111"/>))
    svg.should contain(%(<rect x="1" y="2" width="3" height="4" rx="5" fill="red"/>))
    svg.should contain(%(<circle cx="10" cy="10" r="2.13" fill="blue"/>))
    svg.index!("red").should be < svg.index!("blue")
  end

  it "escapes text and turns underscores in attribute names into dashes" do
    svg = Vivant::Canvas.new(10, 10).text(1, 2, "a < b & c", size: 12, anchor: "middle").to_s
    svg.should contain("a &lt; b &amp; c</text>")
    svg.should contain(%(font-size="12"))
    svg.should contain(%(text-anchor="middle"))
  end

  it "draws polygons from points" do
    svg = Vivant::Canvas.new(10, 10).polygon([{0, 0}, {4, 0}, {2, 3.5}], fill: "white").to_s
    svg.should contain(%(<polygon points="0,0 4,0 2,3.5" fill="white"/>))
  end

  it "draws a viewport as a nested, clipped coordinate system" do
    canvas = Vivant::Canvas.new(100, 100)
    canvas.viewport(10, 20, 50, 50, view: {0, 0, 5.5, 5}) { |inner| inner.circle(2, 2, 0.5, fill: "white") }
    canvas.rect(0, 0, 1, 1, fill: "red")
    svg = canvas.to_s

    svg.should contain(%(<svg x="10" y="20" width="50" height="50" viewBox="0 0 5.5 5">\n<circle cx="2" cy="2" r="0.5" fill="white"/>\n</svg>\n<rect))
  end

  it "keeps the outer coordinates in a viewport without a view" do
    svg = Vivant::Canvas.new(100, 100).viewport(10, 20, 50, 50, &.rect(0, 0, 9, 9)).to_s
    svg.should contain(%(<svg x="10" y="20" width="50" height="50">))
  end

  it "can be rendered more than once" do
    canvas = Vivant::Canvas.new(10, 10, background: "black")
    canvas.to_s.should eq(canvas.to_s)
  end
end

describe Vivant::Timeline do
  it "rejects an empty timeline" do
    expect_raises(ArgumentError) { Vivant::Timeline.new([] of Float64) }
  end

  it "samples evenly paced steps" do
    frames = Vivant::Timeline.even(2, 1.0).frames(4)
    frames.map(&.step).should eq([0, 0, 0, 0, 1, 1, 1, 1, 1])
    frames.map(&.progress).should eq([0.0, 0.25, 0.5, 0.75, 0.0, 0.25, 0.5, 0.75, 1.0])
    frames.map(&.index).should eq((0..8).to_a)
  end

  it "shows the start during lead-in and the end during hold" do
    frames = Vivant::Timeline.even(1, 1.0, lead_in: 1.0, hold: 1.0).frames(2)
    frames.map(&.position).should eq([0.0, 0.0, 0.0, 0.5, 1.0, 1.0, 1.0])
  end

  describe ".paced" do
    it "keeps the head and tail slow and fits the middle into the blur time" do
      timeline = Vivant::Timeline.paced(1000, head: 10, tail: 5, slow: 0.5, blur: 4.0, ramp: 0.7)
      timeline.steps.should eq(1000)
      timeline.durations.first(10).should eq(Array.new(10, 0.5))
      timeline.durations.last(5).should eq(Array.new(5, 0.5))
      timeline.durations[10...-5].sum.should be_close(4.0, 1e-9)
      timeline.durations[10...-5].all? { |seconds| seconds < 0.5 }.should be_true
    end

    it "speeds up after the head and slows down before the tail" do
      middle = Vivant::Timeline.paced(200, head: 5, tail: 5).durations[5...-5]
      middle.first(20).each_cons_pair { |a, b| a.should be > b }
      middle.last(20).each_cons_pair { |a, b| a.should be < b }
    end

    it "is slow throughout when there are too few steps for a blur" do
      Vivant::Timeline.paced(10, head: 12, tail: 4, slow: 0.25).durations.should eq(Array.new(10, 0.25))
    end

    it "never moves backwards and ends on the finished state" do
      frames = Vivant::Timeline.paced(500).frames(25)
      frames.each_cons_pair { |a, b| b.position.should be >= a.position }
      frames.first.position.should eq(0.0)
      frames.last.position.should eq(500.0)
    end
  end

  it "stretches steps by a weight, leaving lead-in and hold alone" do
    timeline = Vivant::Timeline.even(3, 0.5, lead_in: 1.0, hold: 2.0).weighted { |step| step + 1 }
    timeline.durations.should eq([0.5, 1.0, 1.5])
    timeline.lead_in.should eq(1.0)
    timeline.hold.should eq(2.0)
  end
end

describe Vivant::Renderer do
  it "reports a missing ffmpeg" do
    renderer = Vivant::Renderer.new(ffmpeg: "vivant-no-such-ffmpeg")
    expect_raises(Vivant::Error, /is ffmpeg installed/) do
      renderer.render(File.tempname("vivant", ".gif")) { |sink| sink << Vivant::Canvas.new(4, 4) }
    end
  end

  it "refuses to render zero frames" do
    expect_raises(Vivant::Error, /no frames/) do
      Vivant::Renderer.new.render(File.tempname("vivant", ".gif")) { }
    end
  end

  if Process.find_executable("ffmpeg")
    it "writes a gif" do
      path = File.tempname("vivant", ".gif")
      begin
        Vivant.render(path, Vivant::Timeline.even(3, 0.2), fps: 10) do |frame|
          Vivant::Canvas.new(32, 16, background: "#111").rect(frame.position * 8, 4, 8, 8, fill: "white")
        end
        File.open(path, &.read_string(6)).should eq("GIF89a")
      ensure
        File.delete?(path)
      end
    end
  else
    pending "writes a gif (ffmpeg not installed)"
  end
end
