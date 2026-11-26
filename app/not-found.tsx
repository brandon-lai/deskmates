import Link from "next/link"

import { buttonVariants } from "@/components/ui/button"
import { EmptyDesk } from "@/components/empty-desk"

export const metadata = { title: "Empty desk | deskmates" }

export default function NotFound() {
  return (
    <main className="p-2 sm:p-4">
      <section
        className="stage grid min-h-[calc(100svh-1rem)] content-center items-center gap-10 sm:min-h-[calc(100svh-2rem)] lg:grid-cols-[auto_auto] lg:justify-center lg:gap-24"
        aria-labelledby="nf-title"
      >
        <div className="grid justify-items-start gap-5">
          <h1 id="nf-title" className="hero-title">
            Nobody works here.
          </h1>
          <p className="hero-lede">
            This page doesn&rsquo;t exist, or it moved to another desk.
          </p>
          <Link
            href="/"
            className={buttonVariants({ size: "lg", className: "mt-3" })}
          >
            Back to the shelf
          </Link>
        </div>
        <EmptyDesk caption="No page at this address" />
      </section>
    </main>
  )
}
