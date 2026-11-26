// Restyled from shadcn base-nova: a birch track with a leaf-green fill, since
// the one slider on the site grows a plant. The thumb's hit area is 44px.
import { Slider as SliderPrimitive } from "@base-ui/react/slider"
import { cn } from "cn"

function Slider({
  className,
  defaultValue,
  value,
  min = 0,
  max = 100,
  children,
  thumbLabel,
  ...props
}: SliderPrimitive.Root.Props & {
  /** Base UI's Label names the group, not the range input, so name the thumb too. */
  thumbLabel?: string
}) {
  const _values = Array.isArray(value)
    ? value
    : Array.isArray(defaultValue)
      ? defaultValue
      : [min, max]

  return (
    <SliderPrimitive.Root
      className={cn(
        "flex flex-wrap items-center justify-between gap-x-4 data-horizontal:w-full",
        className
      )}
      data-slot="slider"
      defaultValue={defaultValue}
      value={value}
      min={min}
      max={max}
      thumbAlignment="edge"
      {...props}
    >
      {children}
      <SliderPrimitive.Control className="relative flex h-11 w-full touch-none items-center select-none data-disabled:opacity-50">
        <SliderPrimitive.Track
          data-slot="slider-track"
          className="relative h-2.5 w-full grow overflow-hidden rounded-full bg-birch shadow-(--shadow-track) select-none"
        >
          <SliderPrimitive.Indicator
            data-slot="slider-range"
            className="h-full bg-leaf select-none"
          />
        </SliderPrimitive.Track>
        {Array.from({ length: _values.length }, (_, index) => (
          <SliderPrimitive.Thumb
            data-slot="slider-thumb"
            key={index}
            getAriaLabel={thumbLabel ? () => thumbLabel : undefined}
            className="relative block size-6 shrink-0 rounded-full border-2 border-(--leaf-deep) bg-card shadow-(--shadow-quiet) outline-hidden select-none after:absolute after:-inset-2.5 has-focus-visible:outline-solid has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-ring"
          />
        ))}
      </SliderPrimitive.Control>
    </SliderPrimitive.Root>
  )
}

function SliderLabel(props: SliderPrimitive.Label.Props) {
  return <SliderPrimitive.Label data-slot="slider-label" {...props} />
}

function SliderValue(props: SliderPrimitive.Value.Props) {
  return <SliderPrimitive.Value data-slot="slider-value" {...props} />
}

export { Slider, SliderLabel, SliderValue }
