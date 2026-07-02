import type { Metadata } from "next";
import "./globals.css";
import { AuthProvider } from "@/lib/auth";

export const metadata: Metadata = {
  title: "CaffeinaTv — Notizie in 60 secondi",
  description: "Short-form Italian news videos. Get the latest stories in under 60 seconds.",
  keywords: ["CaffeinaTv", "Italian news", "short video", "notizie", "60 secondi"],
  openGraph: {
    title: "CaffeinaTv",
    description: "Notizie in 60 secondi",
    type: "website",
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="it">
      <head>
        <meta name="theme-color" content="#000000" />
        <meta name="apple-mobile-web-app-capable" content="yes" />
        <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent" />
      </head>
      <body>
        <AuthProvider>
          {children}
        </AuthProvider>
      </body>
    </html>
  );
}
