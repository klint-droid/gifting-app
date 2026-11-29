import type { CSSProperties } from 'react'

const SNOWFLAKES = Array.from({ length: 24 }, (_, index) => index)

export function SnowOverlay() {
  return (
    <div className="snow" aria-hidden="true">
      {SNOWFLAKES.map((flake) => (
        <span
          key={flake}
          style={
            {
              '--left': `${(flake * 37) % 100}%`,
              '--delay': `${-(flake % 11) * 0.8}s`,
              '--duration': `${9 + (flake % 7)}s`,
            } as CSSProperties
          }
        />
      ))}
    </div>
  )
}
