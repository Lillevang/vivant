module Vivant
  # What one rendered frame shows: *step* is the step in progress (0-based) and
  # *progress* how far through it the frame is, from `0.0` to `1.0`.
  record Frame, index : Int32, step : Int32, progress : Float64 do
    # Steps completed so far as a fraction, e.g. `3.5` halfway through step 3.
    def position : Float64
      step + progress
    end
  end

  # Decides how long each step of a simulation stays on screen, then samples
  # that at a frame rate. Slow steps span many frames; steps shorter than a
  # frame are skipped over, which is what makes the fast part a blur.
  class Timeline
    # Seconds each step takes.
    getter durations : Array(Float64)
    # Seconds spent on the untouched starting state before the first step.
    getter lead_in : Float64
    # Seconds spent on the finished state after the last step.
    getter hold : Float64

    def initialize(@durations : Array(Float64), *, @lead_in : Float64 = 0.0, @hold : Float64 = 0.0)
      raise ArgumentError.new("a timeline needs at least one step") if @durations.empty?
    end

    # Every step takes the same *seconds*.
    def self.even(steps : Int32, seconds : Float64, *, lead_in : Float64 = 0.0, hold : Float64 = 0.0) : Timeline
      new(Array.new(steps, seconds), lead_in: lead_in, hold: hold)
    end

    # Slow enough to follow at both ends, a blur in between: the first *head*
    # and last *tail* steps take *slow* seconds each, and everything between
    # them is squeezed into about *blur* seconds, speeding up after the head and
    # slowing down again before the tail.
    #
    # *ramp* (0..1) sets how gently it changes speed: each step of the ramp
    # takes that fraction of the time of the one before, so 0.85 eases in over
    # twenty or so steps while 0.5 is at full speed after five. The two ramps
    # take about `2 * slow * ramp / (1 - ramp)` seconds between them; if *blur*
    # is shorter than that, the middle takes that long instead.
    def self.paced(steps : Int32, *, head : Int32 = 12, tail : Int32 = 4,
                   slow : Float64 = 0.5, blur : Float64 = 8.0, ramp : Float64 = 0.85,
                   lead_in : Float64 = 1.0, hold : Float64 = 3.0) : Timeline
      middle = steps - head - tail
      return even(steps, slow, lead_in: lead_in, hold: hold) if middle <= 0

      # How "slow" each middle step still is: close to 1 next to the head or
      # tail, falling off geometrically towards the centre.
      weights = Array.new(middle) { |i| ramp ** Math.min(i + 1, middle - i) }
      # The fastest step duration, chosen so the middle adds up to *blur*.
      fastest = Math.max((blur - slow * weights.sum) / (middle - weights.sum), 0.0)

      durations = Array.new(head, slow)
      weights.each { |weight| durations << fastest + (slow - fastest) * weight }
      durations.concat(Array.new(tail, slow))
      new(durations, lead_in: lead_in, hold: hold)
    end

    # A copy in which each step takes the block's value times as long, for
    # when some steps have more to show than others. The block receives the
    # step's index.
    #
    # ```
    # # Twice as long on the last step.
    # timeline.weighted { |step| step == timeline.steps - 1 ? 2 : 1 }
    # ```
    def weighted(& : Int32 -> Number) : Timeline
      scaled = @durations.map_with_index { |seconds, step| seconds * yield step }
      Timeline.new(scaled, lead_in: @lead_in, hold: @hold)
    end

    def steps : Int32
      @durations.size
    end

    # Total running time in seconds, including lead-in and hold.
    def duration : Float64
      @lead_in + @durations.sum + @hold
    end

    def frame_count(fps : Int32) : Int32
      (duration * fps).ceil.to_i + 1
    end

    # Yields every frame in order at *fps* frames per second.
    def each_frame(fps : Int32, & : Frame ->) : Nil
      step = 0
      step_start = 0.0
      frame_count(fps).times do |index|
        time = index / fps - @lead_in
        while step < steps - 1 && time >= step_start + @durations[step]
          step_start += @durations[step]
          step += 1
        end
        length = @durations[step]
        progress = length > 0 ? Vivant.clamp01((time - step_start) / length) : 1.0
        yield Frame.new(index, step, time <= 0 ? 0.0 : progress)
      end
    end

    def frames(fps : Int32) : Array(Frame)
      result = [] of Frame
      each_frame(fps) { |frame| result << frame }
      result
    end
  end
end
