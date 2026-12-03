require "html"

module Vivant
  # One frame, built up as SVG. Shapes are drawn in call order, later ones on
  # top. Coordinates are in pixels with the origin at the top left.
  #
  # ```
  # canvas = Vivant::Canvas.new(200, 100, background: "#111")
  # canvas.rect(20, 20, 40, 40, fill: "tomato", radius: 6)
  # canvas.text(80, 48, "hello", fill: "white")
  # File.write("frame.svg", canvas)
  # ```
  class Canvas
    getter width : Int32
    getter height : Int32

    def initialize(@width : Int32, @height : Int32, background : String? = nil)
      @body = IO::Memory.new
      rect(0, 0, width, height, fill: background) if background
    end

    def rect(x : Number, y : Number, width : Number, height : Number, *,
             fill : String = "none", stroke : String? = nil, stroke_width : Number? = nil,
             radius : Number? = nil, opacity : Number? = nil) : self
      element("rect", x: x, y: y, width: width, height: height, rx: radius,
        fill: fill, stroke: stroke, stroke_width: stroke_width, opacity: opacity)
    end

    def circle(cx : Number, cy : Number, r : Number, *,
               fill : String = "none", stroke : String? = nil, stroke_width : Number? = nil,
               opacity : Number? = nil) : self
      element("circle", cx: cx, cy: cy, r: r,
        fill: fill, stroke: stroke, stroke_width: stroke_width, opacity: opacity)
    end

    def line(x1 : Number, y1 : Number, x2 : Number, y2 : Number, *,
             stroke : String, stroke_width : Number = 1, opacity : Number? = nil) : self
      element("line", x1: x1, y1: y1, x2: x2, y2: y2,
        stroke: stroke, stroke_width: stroke_width, stroke_linecap: "round", opacity: opacity)
    end

    # A closed shape through *points*, given as `{x, y}` pairs.
    def polygon(points : Enumerable({Number, Number}), *,
                fill : String = "none", stroke : String? = nil, stroke_width : Number? = nil,
                opacity : Number? = nil) : self
      list = points.join(' ') { |(x, y)| "#{number(x)},#{number(y)}" }
      element("polygon", points: list,
        fill: fill, stroke: stroke, stroke_width: stroke_width, opacity: opacity)
    end

    # Draws *content* with its baseline at *y*. *anchor* is `"start"`,
    # `"middle"` or `"end"` and says which part of the text sits at *x*.
    def text(x : Number, y : Number, content, *,
             size : Number = 16, fill : String = "black", anchor : String = "start",
             family : String = "monospace", weight : String? = nil, opacity : Number? = nil) : self
      element("text", content.to_s, x: x, y: y, font_size: size, font_family: family,
        font_weight: weight, text_anchor: anchor, fill: fill, opacity: opacity)
    end

    # Draws into the *width* by *height* region at (*x*, *y*) using a coordinate
    # system of its own. Inside the block the origin is the region's top left;
    # anything drawn outside the region is clipped away.
    #
    # *view* is the `{x, y, width, height}` rectangle of the block's
    # coordinates that should fill the region, scaled evenly and centred, so
    # lengths such as radii and stroke widths scale with it. This is how to
    # draw a map in its own units, or to zoom in on a part of one:
    #
    # ```
    # canvas.viewport(20, 20, 200, 200, view: {0, 0, 50, 50}) do
    #   canvas.circle(25, 25, 0.5, fill: "white") # the middle of a 50x50 map
    # end
    # ```
    #
    # Viewports can be nested.
    def viewport(x : Number, y : Number, width : Number, height : Number, *,
                 view : {Number, Number, Number, Number}? = nil, & : self ->) : self
      open_tag("svg", x: x, y: y, width: width, height: height,
        view_box: view.try(&.join(' ') { |value| number(value) }))
      @body << ">\n"
      yield self
      @body << "</svg>\n"
      self
    end

    # Writes the frame as a complete SVG document.
    def to_s(io : IO) : Nil
      io << %(<svg xmlns="http://www.w3.org/2000/svg" width="#{@width}" height="#{@height}" )
      io << %(viewBox="0 0 #{@width} #{@height}">\n)
      io << @body
      io << "</svg>\n"
    end

    private def element(name : String, content : String? = nil, **attributes) : self
      open_tag(name, **attributes)
      if content
        @body << '>'
        HTML.escape(content, @body)
        @body << "</" << name << ">\n"
      else
        @body << "/>\n"
      end
      self
    end

    # Writes `<name attr="value" ...` without closing the tag.
    private def open_tag(name : String, **attributes) : Nil
      @body << '<' << name
      attributes.each do |key, value|
        next if value.nil?
        @body << ' ' << attribute_name(key) << %(=")
        HTML.escape(value.is_a?(Number) ? number(value) : value.to_s, @body)
        @body << '"'
      end
    end

    private def attribute_name(key : Symbol) : String
      key == :view_box ? "viewBox" : key.to_s.tr("_", "-")
    end

    # Two decimals is finer than a pixel and keeps frames small.
    private def number(value : Number) : String
      value.is_a?(Float) ? value.round(2).to_s : value.to_s
    end
  end
end
