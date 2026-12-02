module Vivant
  # Linear interpolation from *a* to *b*; *t* is not clamped.
  def self.lerp(a : Number, b : Number, t : Number) : Float64
    a.to_f + (b.to_f - a.to_f) * t
  end

  # Clamps *t* to `0.0..1.0`.
  def self.clamp01(t : Number) : Float64
    t.to_f.clamp(0.0, 1.0)
  end

  # Smoothstep: starts and ends slowly. *t* is clamped to `0.0..1.0`.
  def self.ease(t : Number) : Float64
    t = clamp01(t)
    t * t * (3.0 - 2.0 * t)
  end

  # Maps *t* from the range *from*..*to* onto `0.0..1.0`, clamped. Useful for
  # giving one part of a step its own progress, e.g. `phase(progress, 0.0, 0.6)`
  # for something that should finish 60% of the way through.
  def self.phase(t : Number, from : Number, to : Number) : Float64
    clamp01((t.to_f - from) / (to.to_f - from))
  end
end
