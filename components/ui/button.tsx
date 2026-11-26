// Restyled from shadcn base-nova: tactile "toy button" faces from DESIGN.md,
// named transition properties, 44px targets and a 0.97 press.
import { Button as ButtonPrimitive } from "@base-ui/react/button"
import { cva, type VariantProps } from "class-variance-authority"
import { cn } from "cn"

const buttonVariants = cva(
  "group/button inline-flex shrink-0 items-center justify-center gap-2 rounded-lg border bg-clip-padding font-sans font-bold whitespace-nowrap no-underline transition-[background-color,border-color,color,scale] duration-(--dur-press) ease-(--ease-out) outline-hidden select-none [-webkit-tap-highlight-color:transparent] focus-visible:outline-solid focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring not-disabled:not-data-disabled:active:scale-[0.97] disabled:pointer-events-none disabled:opacity-50 motion-reduce:transition-none data-disabled:pointer-events-none data-disabled:opacity-50 [&_svg]:pointer-events-none [&_svg]:shrink-0 [&_svg:not([class*='size-'])]:size-[1.125rem]",
  {
    variants: {
      variant: {
        default:
          "border-(--primary-edge) bg-primary text-primary-foreground shadow-[inset_0_1px_0_var(--primary-hi),var(--shadow-quiet)] hover:bg-(--primary-hover)",
        secondary:
          "border-(--edge-quiet) bg-card text-card-foreground shadow-(--shadow-quiet) hover:bg-(--card-hover)",
        ghost:
          "border-transparent bg-transparent text-foreground hover:bg-accent",
        link: "h-auto border-transparent px-0 text-foreground underline hover:text-primary",
      },
      size: {
        default: "h-11 px-4 text-base",
        lg: "h-12 px-5 text-[1.0625rem]",
        icon: "size-11",
      },
    },
    defaultVariants: {
      variant: "default",
      size: "default",
    },
  }
)

function Button({
  className,
  variant = "default",
  size = "default",
  ...props
}: ButtonPrimitive.Props & VariantProps<typeof buttonVariants>) {
  return (
    <ButtonPrimitive
      data-slot="button"
      className={cn(buttonVariants({ variant, size, className }))}
      {...props}
    />
  )
}

export { Button, buttonVariants }
