"use client"

// Restyled from shadcn base-nova: the pressed state is a strip of Dymo tape
// (dark tape, light lettering), the shelf's own label material.
import { Toggle as TogglePrimitive } from "@base-ui/react/toggle"
import { cva, type VariantProps } from "class-variance-authority"
import { cn } from "cn"

const toggleVariants = cva(
  "group/toggle inline-flex items-center justify-center gap-2 rounded-lg border font-sans font-bold whitespace-nowrap transition-[background-color,border-color,color,scale] duration-(--dur-press) ease-(--ease-out) outline-hidden select-none [-webkit-tap-highlight-color:transparent] focus-visible:outline-solid focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring not-disabled:active:scale-[0.97] disabled:pointer-events-none disabled:opacity-50 aria-pressed:border-tape aria-pressed:bg-tape aria-pressed:text-tape-ink motion-reduce:transition-none [&_svg]:pointer-events-none [&_svg]:shrink-0 [&_svg:not([class*='size-'])]:size-[1.125rem]",
  {
    variants: {
      variant: {
        default:
          "border-(--edge-quiet) bg-card text-card-foreground shadow-(--shadow-quiet) hover:not-aria-pressed:bg-(--card-hover)",
      },
      size: {
        default: "h-11 min-w-11 px-4 text-base",
        sm: "h-10 min-w-10 px-3.5 text-[0.9375rem]",
      },
    },
    defaultVariants: {
      variant: "default",
      size: "default",
    },
  }
)

function Toggle({
  className,
  variant = "default",
  size = "default",
  ...props
}: TogglePrimitive.Props & VariantProps<typeof toggleVariants>) {
  return (
    <TogglePrimitive
      data-slot="toggle"
      className={cn(toggleVariants({ variant, size, className }))}
      {...props}
    />
  )
}

export { Toggle, toggleVariants }
