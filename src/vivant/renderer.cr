require "file_utils"

module Vivant
  # Turns a sequence of SVG frames into an animation. Frames are written to a
  # temporary directory and handed to ffmpeg, which rasterises them itself (it
  # needs to be built with librsvg). The output format follows the file
  # extension: `.gif` gets a palette tuned to the frames, anything else
  # (`.mp4`, `.webm`, ...) uses ffmpeg's defaults.
  class Renderer
    FRAME_PATTERN = "frame_%06d.svg"

    # Where frames go while rendering. Anything whose `to_s` produces an SVG
    # document can be appended; a `Canvas` is the usual choice.
    class Sink
      getter count = 0

      def initialize(@directory : String)
      end

      def <<(frame) : self
        File.write(File.join(@directory, FRAME_PATTERN % @count), frame)
        @count += 1
        self
      end
    end

    def initialize(@fps : Int32 = 25, @ffmpeg : String = "ffmpeg")
    end

    def render(path : String | Path, & : Sink ->) : Nil
      directory = File.tempname("vivant")
      Dir.mkdir(directory)
      begin
        sink = Sink.new(directory)
        yield sink
        raise Error.new("nothing to render: no frames were added") if sink.count.zero?
        encode(File.join(directory, FRAME_PATTERN), path.to_s)
      ensure
        FileUtils.rm_rf(directory)
      end
    end

    private def encode(frames : String, path : String) : Nil
      errors = IO::Memory.new
      status = begin
        Process.run(@ffmpeg, arguments(frames, path), output: :close, error: errors)
      rescue ex : File::NotFoundError
        raise Error.new("could not run #{@ffmpeg}: is ffmpeg installed?", cause: ex)
      end
      raise Error.new("ffmpeg failed: #{errors.to_s.strip}") unless status.success?
    end

    private def arguments(frames : String, path : String) : Array(String)
      args = ["-y", "-loglevel", "error", "-f", "image2", "-framerate", @fps.to_s, "-i", frames]
      if path.downcase.ends_with?(".gif")
        # One palette built from the whole animation keeps flat colours flat.
        args << "-vf" << "split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=none"
        args << "-loop" << "0"
      else
        args << "-pix_fmt" << "yuv420p"
      end
      args << path
    end
  end
end
