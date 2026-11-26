import type { Metadata, Viewport } from "next"

import { SITE_URL } from "@/lib/site"

import "@/scene/scene.css"
import "./globals.css"

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: "deskmates: your coding agents, at their desks",
  description:
    "A tiny shelf for your Mac desktop. Claude Code, Codex and Copilot CLI each get a robot at its own desk, acting out what the agent is doing right now.",
  applicationName: "deskmates",
  authors: [{ name: "Brandon Lai", url: "https://github.com/brandon-lai" }],
  openGraph: {
    type: "website",
    url: "/",
    siteName: "deskmates",
    title: "deskmates: your coding agents, at their desks",
    description:
      "Claude Code, Codex and Copilot CLI as tiny robots on your desktop.",
  },
  twitter: {
    card: "summary_large_image",
    title: "deskmates: your coding agents, at their desks",
    description:
      "Claude Code, Codex and Copilot CLI as tiny robots on your desktop.",
  },
}

export const viewport: Viewport = {
  themeColor: "#f2f8fb",
  colorScheme: "light",
}

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  )
}
